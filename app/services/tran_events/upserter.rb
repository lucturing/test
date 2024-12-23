# There are several types of transaction workflows:
# single message and double message
# you can have a hold -> hold_release -> clearance for normal card swipes
# but then if that tx gets refunded, youll have a new trace_id but only the clearance stage.
# This is the single vs double message. Single is just "auth and clear" or just "clear" all at once
#
# Additionally, some never go to clearance, you can see a hold -> hold_release and thats the end.
# Hulu does this for checking your account has money in it before letting you save that payment method.
#
# Permutations:
# hold -50.00, release 50.00, hold -159.95. hold expires and release 159.95
# hold -50.00, release 50.00, hold -159.95. later release 159.95 and clear -159.95
# hold -50.00, hold expires to release 50.00
# clear -50.00, no holds or releases
# hold_release should never exist solo. should always have holds before it (cant release what isnt held)
# clear +225.00, clear +5250.00, clear +1000.00 (e.g. check deposit)
# clear +225.00, clear -225.00 (returned check or transfer or something)

# TL;DR facts:
# the amount can change between hold and clearance - e.g. leaving a tip at a restaurant
# you can have a hold and hold release only w/ no money processed
# you can have a full hold, hold_release, and clearing event chain.
# you can have a single clearing event chain.
# trace ID indicates its card transaction related, but doesnt necessarily have a card event
module TranEvents
  class Upserter
    attr_reader :account,
                :data,
                :tx,
                :subaccount_adjuster,
                :matched_transfer,
                :is_new_tx

    def initialize(account:, data:)
      @account = account
      @data = OpenStruct.new(data)
      @is_new_tx = false
    end

    # In cases of disputes on a trace id, we will receive the same trace id for a transaction series
    # that includes chargeback transactions. These MUST be pulled out into their own separate rollup
    # for each of the chargeback 'types'. For these, we use a modified trace id so that theyre treated
    # as distinct Tran rollups.
    def chargeback_type
      @chargeback_type ||=
        if data.desc&.downcase&.include?('- chargeback provisional')
          'chargeback-provisional'
        elsif data.desc&.downcase&.include?('- chargeback reversal provisional')
          'chargeback-reversal-provisional'
        elsif data.desc&.downcase&.include?('- chargeback')
          'chargeback'
        end
    end

    def modified_trace_id
      chargeback_type ? "#{data.trace_id}-#{chargeback_type}" : data.trace_id
    end

    def process
      # must use the modified trace id depending on chargeback vs non
      data.trace_id = modified_trace_id

      if !data.trace_id.starts_with?('ach_') && (tran_event.persisted? && tran_event.tran)
        # no need to do an update on it, data should be immutable on tran events
        return tran_event.tran
      end

      upsert_trace_id
      update_tran_event
      return nil unless tran_event.persisted?

      @tx = Tran.find_by(external_trace_id: tran_event.trace_id)
      handler =
        Transactions::Handlers::Creator.new(
          data:,
          account: tran_event.account
        )
      unless tx
        begin
          @tx = handler.process
          @is_new_tx = true
        rescue ActiveRecord::RecordNotUnique
          @tx = Tran.find_by(external_trace_id: tran_event.trace_id)
        rescue ActiveModel::RangeError
          return nil
        end
      end

      unless tx&.persisted?
        ErrorLog.create(
          message: 'Transaction could not persist',
          location: 'TranEvents::Upserter#process.85',
          data: data.to_h.merge(error: tx&.errors&.full_messages)
        )
        return nil
      end

      # updates for ALL tran event types
      tran_event.tran = tx
      tran_event.processed_at = Time.current unless tran_event.processed_at

      # Get the updater object to pull select things off it.
      upd = Transactions::Handlers::Updater.new(tx:, data:)
      @matched_transfer = upd.matched_transfer
      new_transfer_match = tx.transfer_id.nil? && matched_transfer.present?
      original_amount = tx.amount_in_cents
      was_archived = tx.archived_at.present?

      # check for updates to the ACH id
      tx.scheduled_settlement_at = matched_transfer&.scheduled_settlement

      # @todo investigate getting rid of this - it happens in the tx creator already.
      if new_transfer_match
        tx.transfer_id = matched_transfer.id
        tx.tp_ach_id = tran_event.ach_id
      end

      tx.chargeback_type = chargeback_type

      tx.amount_in_cents = sum_of_amounts_for_trace_id_in_cents
      tx.pending = in_pending_state?

      if in_archived_state?
        tx.archived_at = Time.current
        tx.archived_reason = 'hold released'
      else
        tx.archived_at = nil
        tx.archived_reason = nil
      end

      # Update metadata to the most recent events data
      clearance_or_recent =
        events_for_trace_id
        .order(:extended_timestamp)
        .where.not(
          external_type: [TranEvent::HOLD_KEY, TranEvent::RELEASE_KEY]
        )
        .last || events_for_trace_id.order(:extended_timestamp).last

      if clearance_or_recent.present?
        tx.tp_id = clearance_or_recent.external_id
        tx.tp_type = clearance_or_recent.external_type
        tx.account_balance_in_cents =
          clearance_or_recent.account_balance_in_cents
      end

      # handle name and description for updates
      unless is_new_tx
        tx_create_params =
          Transactions::Presenters::BaseParamsFromTp.new.format(
            data:,
            bank_client: tx.account.bank_client
          )
        tx.name = tx_create_params[:name] if tx.machine_name_editable?
        tx.description = tx_create_params[:description]
      end

      # record clearance time
      if this_event_clears? && !tx.clearance_processed_at
        tx.clearance_processed_at = Time.current
        trace.update(clearance_processed_at: Time.current) if trace
      end

      tran_event.save!
      tx.save!

      if tx.check_deposit && tx.check_deposit.transaction_appeared_at.nil?
        tx.check_deposit.update(transaction_appeared_at: Time.current)
      end

      # the amount is changing while the tx has been applied to an active subaccount
      # this is for pending card transactions and all check deposit transactions
      subaccount_needs_adjusted = if tx.check_deposit
                                    tx.subaccount&.active?
                                  elsif tx.transfer_id.nil? && tx.subaccount&.active?
                                    original_amount != tx.amount_in_cents
                                  else
                                    false
                                  end

      needs_new_subaccount_assignment = tx.transfer_id.nil? && tx.subaccount&.active? && is_new_tx

      if new_transfer_match
        # This is an ACH transaction series, run the disburser,
        # it handles immediate release or holds.
        Transfers::Disburser.new(tx:).process
      elsif subaccount_needs_adjusted
        subaccount = tx.subaccount
        prior_envelope_amount = tx.envelope_amount_in_cents
        if was_archived
          original_amount = if tx.credit?
                              tx.ledger_items.where(
                                debit_amount_in_cents: 0
                              ).order(:id).last&.credit_amount_in_cents || 0
                            else
                              -(tx.ledger_items.where(
                                credit_amount_in_cents: 0
                              ).order(:id).last&.debit_amount_in_cents || 0)
                            end
        end
        was_full_applied =
          original_amount == prior_envelope_amount

        amount_to_apply = if tx.credit?
                            # full amounts on credits
                            tx.amount_in_cents
                          elsif was_full_applied
                            # if it was fully applied, apply the new amount
                            tx.amount_in_cents
                          else
                            # if it was partially applied, keep the old amount
                            prior_envelope_amount
                          end

        editor = Transactions::Editor.new(tx:, editor: nil)
        # Revert the previously applied amount
        editor.revert_from_subaccount(subaccount:)
        # Apply the new amount
        applied = editor.apply_to_subaccount(
          subaccount:,
          envelope_amount_in_cents: amount_to_apply,
          allow_partial: true,
          bypass_association_check: true
        )

        unless applied
          ErrorLog.create(
            source: tx,
            location: "#{self.class}#process",
            data: {
              condition: 'the amount is changing while the tx has been applied to an active subaccount',
              id: tx.id,
              subaccount_id: subaccount.id,
              editor_errors: editor.errors
            },
            message:
              'Transaction was not assigned to the correct subaccount'
          )
          tx.update(
            subaccount_id: nil,
            envelope_amount_in_cents: 0
          )
        end
      elsif needs_new_subaccount_assignment
        # the tx needs applied to a subaccount, and the subaccount is active.
        editor = Transactions::Editor.new(tx:, editor: nil)
        editor.apply_to_subaccount(
          subaccount: tx.subaccount,
          allow_partial: true
        )
        if tx.reload.subaccount_id.nil?
          ErrorLog.create(
            source: tx,
            location: "#{self.class}#process",
            data: {
              condition: 'the tx needs applied to a subaccount, and the subaccount is active.',
              id: tx.id,
              subaccount_id: subaccount.id,
              editor_errors: editor.errors
            },
            message:
              'Transaction was not assigned to the correct subaccount'
          )
        end
      end

      tx # always return the transaction object
    end

    def tran_event
      @tran_event ||= TranEvent.find_or_initialize_by(external_id: data.id)
    end

    def update_tran_event
      tran_event.update(
        account:,
        trace_id: modified_trace_id,
        account_balance_in_cents: (BigDecimal(data.balance) * 100).to_i,
        amount_in_cents: (BigDecimal(data.amount) * 100).to_i,
        check_number: data.check_number,
        date: data.date,
        desc: data.desc,
        extended_timestamp: data.extended_timestamp,
        external_type: data.type,
        fingerprint: data.fingerprint,
        summary: data.summary,
        ach_id:
          data.trace_id.starts_with?('ach_') ? data.trace_id : data.ach_id,
        billpay_payment_id: data.billpay_payment_id,
        book_id: data.book_id,
        check_id: data.check_id,
        wire_id: data.wire_id,
        type_source: data.type_source,
        related_transfer_ids: data.related_transfer_ids || [],
        chargeback_type:
      )
    rescue ActiveRecord::RecordNotUnique
      # if race condition, stop - dont continue, the other thread is working on it
      nil
    end

    private

    def trace
      @trace ||=
        begin
          Trace.find_or_create_by(trace_id: tran_event.trace_id)
        rescue ActiveRecord::RecordNotUnique
          Trace.find_by(trace_id: tran_event.trace_id)
        end
    end

    def upsert_trace_id
      return nil if tran_event.trace_id.blank?

      trace.valid? ? nil : trace
    end

    def events_for_trace_id
      @events_for_trace_id ||= trace&.tran_events || TranEvent.none
    end

    def is_ach?
      trace.trace_id.starts_with?('ach_')
    end

    def is_check?
      trace.trace_id.starts_with?('chk_')
    end

    def sum_of_amounts_for_trace_id_in_cents
      @sum_of_amounts_for_trace_id_in_cents ||=
        if is_ach?
          # this is lazy for now - basically ACH Credit has a
          # debit transaction hold, then later a few hours later (like, two hours)
          # youll get a hold release and a withdrawal for the amount - so 3 txes
          # for ACH Debit, youll get a deposit and immediately a hold for the amount
          # - so 2 txes. at the settlement time, a third hold release will come in.
          # so when theres only 2 txes, just use the amount of the non-hold.
          if events_for_trace_id.count == 2
            events_for_trace_id
              .where.not(external_type: TranEvent::HOLD_KEY)
              .sum(:amount_in_cents)
          else
            events_for_trace_id.sum(:amount_in_cents)
          end
        else
          # this covers checks and cards, etc.
          events_for_trace_id.sum(:amount_in_cents)
        end
    end

    def a_clearance_exists?
      trace&.clearance_exists?
    end

    def only_holds_exist?
      events_for_trace_id.pluck(:external_type).uniq == [TranEvent::HOLD_KEY]
    end

    def in_pending_state?
      # Updates dont make it this far, only creates. 100% of credit ACH transfer transactions
      # are pending when theyre first created, then a bank hold is applied.
      return tx.credit? if is_ach?

      if is_check?
        # Checks have a graduated release cycle, so sum the amounts to see if all has
        # been released.
        return sum_of_amounts_for_trace_id_in_cents < tx.check_deposit.amount_in_cents
      end

      # This if for cards and other non-ach and non-check deposit objects
      # if it previously cleared, or is now clearing, its not pending
      return false if a_clearance_exists?

      # if there are only holds, its pending
      return true if only_holds_exist?

      # if there are holds and hold releases (should not EVER be a hold release solo)
      # if the amount sum is 0 - all holds have been released and things are zeroed.
      # if amount sum is not 0, theres still outstanding funds to release, so its pending
      sum_of_amounts_for_trace_id_in_cents != 0
    end

    def in_archived_state?
      return false if chargeback_type.present?

      return true if matched_transfer&.status == Transfer::CANCELED_STATUS
      return false if is_ach? # never archive ACH

      # if theres oustanding funds, it cant be archived.
      # if the net sum is zeroed, its in neutral state, so archive
      # there are situations where there is
      # a direct withdrawal then a direct deposit that zeroes it out
      sum_of_amounts_for_trace_id_in_cents == 0
    end

    def this_event_clears?
      tran_event.external_type != TranEvent::HOLD_KEY &&
        tran_event.external_type != TranEvent::RELEASE_KEY
    end
  end
end
