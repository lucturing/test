module RecurringDeposits
  class Suggestions
    attr_reader :account, :include_paycheck_streams

    def initialize(account:, include_paycheck_streams: false)
      @account = account
      @include_paycheck_streams = include_paycheck_streams
    end

    def list
      return [] if account.blank?

      transactions.compact.presence || []
    end

    private

    def transactions
      incoming_automation_items + recurring_transfer_items +
        non_odfi_recurring_items + (
          include_paycheck_streams ? paycheck_items : []
        )
    end

    def recurring_transfer_items
      account
        .recurring_transfers_to
        .where(
          provider: [Transfer::ACH_KEY, Transfer::BOOK_KEY],
          frequency: [
            RecurringDeposits::ScheduleDeriver::WEEKLY,
            RecurringDeposits::ScheduleDeriver::EVERY_OTHER_WEEK,
            RecurringDeposits::ScheduleDeriver::SEMI_MONTHLY,
            RecurringDeposits::ScheduleDeriver::MONTHLY
          ]
        )
        .active
        .left_joins(transfers: :trans)
        .distinct
        .map do |recurring_transfer|
          # Do not suggest if recurring transfer is already used for a recurring deposit
          if RecurringDeposit
             .active
             .not_deleted
             .from_recurring_transfer
             .exists?(recurring_transfer:)
            next
          end

          latest_tran =
            recurring_transfer.trans.where(account:) # handle case where transfer is cross-team
                              .order(:occurred_at).last

          latest_transfer_at =
            recurring_transfer.transfers.maximum(:processed_at)

          Presenters::Suggestion.new(
            latest_tran:,
            source: recurring_transfer,
            average_amount_in_cents: recurring_transfer.amount_in_cents,
            frequency: recurring_transfer.frequency,
            first_date:
              recurring_transfer.transfers.minimum(:transaction_appeared_at),
            next_predicted_date:
              # If a transfer in the series has already been processed, then do not suggest
              # that date as the next predicted date. Fall back to the next date
              if latest_transfer_at
                recurring_transfer.schedule_calc.date_after(
                  date: latest_transfer_at.to_date
                )
              else
                recurring_transfer.schedule_calc.next_date
              end,
            date_editable: false
          )
        end
        .compact
    end

    def incoming_automation_items
      # Grab all automation disbursements that target this account
      # and are sourced from an active automation rule (not instance)
      AutomationDisbursement
        .where(target: account, source: AutomationRule.active.not_deleted)
        .map do |disbursement|
          # Do not suggest if automation disbursement is already used for a recurring deposit
          if RecurringDeposit
             .active
             .not_deleted
             .from_automation_disbursement
             .exists?(automation_disbursement: disbursement)
            next
          end

          # Grab the automation rule that sourced this disbursement
          rule = disbursement.source

          # grab the latest transaction to the current account from any
          # of the automation rule's processed instances
          automation_txes =
            account
            .trans
            .where(
              transfer_id:
                rule
                  .automation_instances
                  .processed
                  .flat_map do |ai|
                    ai.automation_disbursements.pluck(:transfer_id)
                  end
            )
            .order(:occurred_at)

          latest_tran = automation_txes.last
          latest_tran_at = automation_txes.maximum(:occurred_at)

          Presenters::Suggestion.new(
            latest_tran:,
            source: disbursement,
            average_amount_in_cents: disbursement.amount_in_cents,
            frequency: rule.automation.frequency,
            first_date: automation_txes.minimum(:occurred_at),
            next_predicted_date:
              # If there is already a latest transaction, then do not suggest
              # that date as the next predicted date. Fall back to the next date
              if latest_tran_at
                rule.automation.schedule_calc.date_after(date: latest_tran_at)
              else
                rule.automation.schedule_calc.next_date
              end,
            date_editable: false
          )
        end
    end

    def non_odfi_recurring_items
      base_trans
        .group_by(&:name)
        .map do |name, trans|
          # Do not suggest if tx name is already used for a recurring tx deposit
          if RecurringDeposit
             .where(account:)
             .from_transaction
             .not_deleted
             .active
             .joins(:tran)
             .exists?(tran: { name: })
            next
          end

          filtered =
            trans.filter do |tran|
              # If the transaction is not push-to-card, then it is not eligible (Likely a refund)
              next true if tran.card_id.nil?

              tran.is_push_to_card?
            end

          # If there are less than 2 filtered transactions, then it is not eligible to be a suggestion
          next if filtered.length < 2

          deriver =
            RecurringDeposits::ScheduleDeriver.new(
              dates: filtered.map(&:occurred_at)
            )

          # Exclude daily suggestions as they're bad automation targets
          next if deriver.frequency == RecurringDeposits::ScheduleDeriver::DAILY

          # Exclude irregular suggestions if there are less than 3 transactions
          # to avoid false positives
          if deriver.frequency ==
             RecurringDeposits::ScheduleDeriver::IRREGULAR &&
             filtered.length < 3
            next
          end

          latest = filtered.sort_by(&:occurred_at).last

          Presenters::Suggestion.new(
            latest_tran: latest,
            source: latest,
            average_amount_in_cents:
              filtered.sum(&:amount_in_cents) / filtered.length,
            frequency: deriver.frequency,
            first_date: filtered.sort_by(&:occurred_at).first.occurred_at,
            next_predicted_date:
              deriver.schedule.date_after(date: latest.occurred_at),
            date_editable: true,
            tx_count: filtered.length
          )
        end
        .compact
    end

    def paycheck_items
      account
        .paycheck_streams
        .not_archived
        .not_promoted
        .with_automatable_frequency
        .map do |paycheck_stream|
          Presenters::Suggestion.new(
            source: paycheck_stream,
            latest_tran: paycheck_stream.trans.order(:occurred_at).last,
            average_amount_in_cents: paycheck_stream.average_amount_in_cents,
            frequency: paycheck_stream.frequency,
            first_date: paycheck_stream.first_occurrence_at,
            next_predicted_date: paycheck_stream.next_occurrence_at,
            date_editable: true,
            tx_count: paycheck_stream.trans.count
          )
        end
    end

    def base_trans
      account
        .trans
        .where(occurred_at: 3.months.ago..Date.current)
        .not_microdeposit
        .credit
        .where(
          recurring_transfer_frequency: nil,
          transfer_id: nil,
          check_deposit_id: nil,
          recurring_item_stream_id: nil,
          incoming_ach_datum_id: nil
        )
    end
  end
end
