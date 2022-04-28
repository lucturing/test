module CheckDeposits
  class Disburser
    attr_reader :tx, :check_deposit

    def initialize(tx:)
      @tx = tx.reload
      @check_deposit = tx.check_deposit
    end

    def user
      @user ||= check_deposit.creator
    end

    def goal
      check_deposit.to.is_a?(Subaccount) ? check_deposit.to : nil
    end

    def process
      return false unless check_deposit && check_deposit.persisted?
      unless check_deposit.transaction_appeared_at
        check_deposit.update(transaction_appeared_at: tx.created_at)
      end

      return unless goal && goal.active?

      check_deposit.update_completion_estimate
      if PendingDisbursement.where(
           target: goal,
           tran: tx,
           source: check_deposit
         ).exists?
        return
      end
      pd =
        PendingDisbursement.create!(
          amount_in_cents: check_deposit.amount_in_cents.abs,
          target: goal,
          tran: tx,
          source: check_deposit,
          process_on: Date.today # if the tx is here in fbo land, process it now
        )
      pd.process if pd.process_on <= Date.today
    end
  end
end
