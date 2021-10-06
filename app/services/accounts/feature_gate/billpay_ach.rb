module Accounts
  module FeatureGate
    class BillpayAch
      DEPOSIT_THRESHOLD = 1000_00
      attr_reader :account

      def initialize(account: account)
        @account = account
      end

      def qualified?
        meets_direct_deposit_criteria? || meets_ach_credit_criteria?
      end

      private

      def meets_direct_deposit_criteria?
        txes.credit.direct_deposit.sum(:amount_in_cents) > DEPOSIT_THRESHOLD
      end

      def meets_ach_credit_criteria?
        txes
          .joins(:transfer)
          .where(transfer: { from_type: 'Counterparty' })
          .where('trans.created_at <= ?', 30.days.ago)
          .sum(:amount_in_cents) > DEPOSIT_THRESHOLD
      end

      def txes
        @txes ||= account.trans.real.not_hold
      end
    end
  end
end
