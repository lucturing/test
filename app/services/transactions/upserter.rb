module Transactions
  class Upserter
    attr_reader :data, :account

    def initialize(data:, account:)
      @data = OpenStruct.new(data)
      @account = account
    end

    def process
      tx = Tran.find_by(account: account, tp_id: data.id)
      params = params_from_data

      if tx
        run_goal_adjuster = false
        run_transfer_disbursements = false

        if tx.tp_ach_id && !params[:tp_ach_id]
          # if it had an ach id but now doesnt
          ErrorLog.create(
            source: tx,
            message:
              "Tran ##{tx.id} attempt clear tp_ach_id from #{tx.tp_ach_id}",
            location: 'Transactions::Upserter#process'
          )
        elsif !tx.tp_ach_id && params[:tp_ach_id]
          # if it didnt have an ach id but now does
          params[:transfer_id] = matched_ach&.id
          params[:goal_id] = goal&.id
          run_goal_adjuster = true
          run_transfer_disbursements = true
        elsif tx.tp_ach_id != params[:tp_ach_id]
          # if it has an ach id that doesnt match the new one
          ErrorLog.create(
            source: tx,
            message:
              "Tran ##{tx.id} attempt to change tp_ach_id from #{
                tx.tp_ach_id
              } to #{params[:tp_ach_id]}",
            location: 'Transactions::Upserter#process'
          )
        end

        if tx.tp_check_id && !params[:tp_check_id]
          # it had a check id but now it doesnt
          ErrorLog.create(
            source: tx,
            message:
              "Tran ##{tx.id} attempt clear tp_check_id from #{tx.tp_check_id}",
            location: 'Transactions::Upserter#process'
          )
        elsif !tx.tp_check_id && params[:tp_check_id]
          # it didnt have a check id but now does
          params[:check_deposit_id] = matched_check&.id
        elsif tx.tp_check_id != params[:tp_check_id]
          # it has a check id that doesnt match the new one
          ErrorLog.create(
            source: tx,
            message:
              "Tran ##{tx.id} attempt to change tp_check_id from #{
                tx.tp_check_id
              } to #{params[:tp_check_id]}",
            location: 'Transactions::Upserter#process'
          )
        end

        params[:bill_payment_id] = matched_bill_payment&.id

        tx.update(params.except(:name)) # dont update the name - user may have edited.

        Goals::Adjuster.new(tx: tx).process if run_goal_adjuster
        Transfers::Disburser.new(tx: tx).process if run_transfer_disbursements
        if matched_check
          CheckDeposits::CompletionEstimator.new(check_deposit: matched_check)
            .update
        end
      else
        params[:transfer_id] = matched_ach&.id
        params[:goal_id] = goal&.id
        params[:check_deposit_id] = matched_check&.id
        params[:bill_payment_id] = matched_bill_payment&.id
        tx = Tran.create(params)
        Goals::Adjuster.new(tx: tx).process if tx.persisted? && tx.goal_id
        if tx.persisted? && tx.transfer_id
          Transfers::Disburser.new(tx: tx).process
        end
        if matched_check
          CheckDeposits::CompletionEstimator.new(check_deposit: matched_check)
            .update
        end

        if matched_bill_payment
          matched_bill_payment.update(cashed_on: tx.occurred_at)
        end
      end

      matched_ach.estimate_completion if matched_ach

      tx
    end

    def matched_ach
      return nil unless data.ach_id
      @matched_ach ||= Transfer.find_by(tp_id: data.ach_id)
    end

    def matched_check
      return nil unless data.check_id
      @matched_check ||= CheckDeposit.find_by(tp_id: data.check_id)
    end

    def matched_bill_payment
      return nil unless data.billpay_payment_id
      @matched_bill_payment ||=
        BillPayment.find_by(tp_id: data.billpay_payment_id)
    end

    def goal
      return nil unless matched_ach
      if matched_ach.from.is_a?(Goal)
        matched_ach.from
      elsif matched_ach.to.is_a?(Goal)
        matched_ach.to
      else
        # just in case...
        nil
      end
    end

    def params_from_data
      {
        account: account,
        account_balance_in_cents: (BigDecimal(data.balance) * 100).to_i,
        amount_in_cents: (BigDecimal(data.amount) * 100).to_i,
        check_number: data.check_number,
        description: data.desc,
        fingerprint: data.fingerprint,
        name: data.summary,
        original_name: data.summary,
        original_description: data.desc,
        occurred_at: DateTime.parse(data.date),
        pending: false,
        tp_ach_id: data.ach_id,
        tp_billpay_payment_id: data.billpay_payment_id,
        tp_check_id: data.check_id,
        tp_type: data.type || 'purchase',
        tp_wire_id: data.wire_id,
        tp_id: data.id,
        wire: data.wire
      }
    end
  end
end
