module Transactions
  class Upserter
    attr_reader :data, :account

    def initialize(data:, account:)
      @data = OpenStruct.new(data)
      @account = account
    end

    # When changing, please update https://docs.google.com/drawings/d/1JixJl1VKCXUhvY-nptV4laYbiCno0_Bnl4JHR-9VVfw/edit
    def process
      return if params[:amount_in_cents] == 0

      tx = Tran.find_by(account: account, tp_id: data.id)
      tx = tx ? update_existing(tx) : create

      matched_bill_payment&.update(transaction_appeared_at: tx.occurred_at)

      tx
    end

    def update_existing(tx)
      run_transfer_disbursements = false
      run_bill_payment_adjustments = false
      run_check_deposit_disbursements = false
      update_params = params

      if matched_bill_payment
        update_params[:bill_payment_id] = matched_bill_payment&.id
      end

      if !tx.tp_billpay_payment_id && update_params[:tp_billpay_payment_id]
        update_params[:bill_payment_id] = matched_bill_payment&.id
        update_params[:goal_id] = goal&.id
        run_bill_payment_adjustments = true if goal
      elsif tx.tp_billpay_payment_id && !update_params[:tp_billpay_payment_id]
        log(
          "Tran ##{tx.id} attempt clear tp_billpay_payment_id from #{
            tx.tp_billpay_payment_id
          }",
          tx
        )
      elsif tx.tp_billpay_payment_id != update_params[:tp_billpay_payment_id]
        log(
          "Tran ##{tx.id} attempt to change tp_billpay_payment_id from #{
            tx.tp_billpay_payment_id
          } to #{update_params[:tp_billpay_payment_id]}",
          tx
        )
      end

      new_transfer_match =
        update_params[:tp_ach_id].present? ||
          update_params[:tp_book_id].present?
      tx_already_matched = tx.transfer_id.present?

      matched_transfer_is_different =
        if update_params[:tp_ach_id].present?
          update_params[:tp_ach_id] != tx.tp_ach_id
        elsif update_params[:tp_book_id]
          update_params[:tp_book_id] != tx.tp_book_id
        else
          false
        end

      if !tx_already_matched && new_transfer_match
        update_params[:transfer_id] = matched_transfer&.id
        run_transfer_disbursements = true
      elsif tx_already_matched && !new_transfer_match
        log("Tran ##{tx.id} attempt clear tp_ach_id from #{tx.tp_ach_id}", tx)
      elsif matched_transfer_is_different
        log(
          "Tran ##{tx.id} attempt to change tp_ach_id from #{tx.tp_ach_id} to #{
            update_params[:tp_ach_id]
          }",
          tx
        )
      end

      if !tx.tp_check_id && update_params[:tp_check_id]
        update_params[:check_deposit_id] = matched_check&.id
        update_params[:goal_id] = goal&.id
        run_check_deposit_disbursements = true
      elsif tx.tp_check_id && !update_params[:tp_check_id]
        log(
          "Tran ##{tx.id} attempt clear tp_check_id from #{tx.tp_check_id}",
          tx
        )
      elsif tx.tp_check_id != update_params[:tp_check_id]
        log(
          "Tran ##{tx.id} attempt to change tp_check_id from #{
            tx.tp_check_id
          } to #{update_params[:tp_check_id]}",
          tx
        )
      end

      if tx.name_editor_id || tx.vendor_matcher_id ||
           update_params[:name] == tx.original_name
        update_params = update_params.except(:name)
      end

      # dont need to do the lookup every time
      if !tx.card_event_id
        update_params[:card_event_id] = matched_card_event&.id
      end

      tx.update(update_params)

      if run_transfer_disbursements
        Transfers::Disburser.new(tx: tx).process
      elsif run_bill_payment_adjustments
        GoalAdjuster.new(tx: tx, goal: tx.goal).apply
      elsif run_check_deposit_disbursements
        CheckDeposits::Disburser.new(tx: tx).process
      end
      tx
    end

    def create
      create_params = params
      create_params[:transfer_id] = matched_transfer&.id
      create_params[:goal_id] = goal&.id
      create_params[:check_deposit_id] = matched_check&.id
      create_params[:bill_payment_id] = matched_bill_payment&.id
      create_params[:card_event_id] = matched_card_event&.id

      begin
        tx = Tran.create(create_params)
      rescue ActiveRecord::RecordNotUnique
        tx = Tran.find_by(account: account, tp_id: data.id)
        tx = update_existing(tx)
      end

      return tx unless tx.persisted?

      if tx.transfer_id
        Transfers::Disburser.new(tx: tx).process
      elsif tx.bill_payment_id && tx.goal_id
        GoalAdjuster.new(tx: tx, goal: tx.goal).apply
      elsif tx.check_deposit_id
        CheckDeposits::Disburser.new(tx: tx).process
      end

      tx
    end

    def params
      name = data.summary.present? ? data.summary : data.desc
      usable_type =
        if account.miser?
          data.type || 'purchase'
        else
          data.type == 'hold' ? 'card' : data.type || 'purchase'
        end

      @params ||=
        {
          account: account,
          account_balance_in_cents: (BigDecimal(data.balance) * 100).to_i,
          amount_in_cents: (BigDecimal(data.amount) * 100).to_i,
          check_number: data.check_number,
          description: data.desc,
          fingerprint: data.fingerprint,
          name: name,
          original_name: name,
          original_description: data.desc,
          occurred_at: DateTime.parse(data.date),
          pending: false,
          tp_ach_id: data.ach_id,
          tp_book_id: data.book_id,
          tp_billpay_payment_id: data.billpay_payment_id,
          tp_check_id: data.check_id,
          tp_type: usable_type,
          tp_wire_id: data.wire_id,
          tp_id: data.id,
          wire: data.wire,
          type_source: data.type_source,
          external_trace_id: data.trace_id,
          extended_timestamp: data.extended_timestamp,
          related_transfer_ids: data.related_transfer_ids || []
        }
    end

    def log(msg, tx)
      ErrorLog.create(
        source: tx,
        message: msg,
        location: "#{self.class.name}#process"
      )
    end

    def matched_card_event
      @matched_card_event ||= CardEvent.find_by(trace_id: data.trace_id)
    end

    def matched_transfer
      @matched_transfer ||=
        if data.ach_id
          Transfer.find_by(tp_id: data.ach_id)
        elsif data.book_id
          Transfer.find_by(tp_id: data.book_id)
        elsif data.wire_id
          Transfer.find_by(tp_id: data.wire_id)
        else
          nil
        end
    end

    def matched_check
      @matched_check ||=
        data.check_id ? CheckDeposit.find_by(tp_id: data.check_id) : nil
    end

    def matched_bill_payment
      @matched_bill_payment ||=
        if data.billpay_payment_id
          BillPayment.find_by(tp_id: data.billpay_payment_id)
        else
          nil
        end
    end

    # don't match Transfers. They all get run through the Disburser, both
    # direct and multi-disbursement which always spawns a child transaction
    def goal
      if matched_bill_payment && matched_bill_payment&.from.is_a?(Subaccount)
        matched_bill_payment.from
      elsif matched_check && matched_check.to.is_a?(Subaccount)
        matched_check.to
      else
        nil
      end
    end
  end
end
