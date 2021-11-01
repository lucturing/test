module Accounts
  module FeatureGate
    class Wires
      DEPOSIT_THRESHOLD = 5000_00

      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def qualified?
        account_is_old_enough? && meets_deposit_criteria?
      end

      private

      def account_is_old_enough?
        account
          .users
          .map { |u| u.accounts.not_closed }
          .flatten
          .select { |a| a.created_at.to_date < 90.days.ago }
          .present?
      end

      def meets_deposit_criteria?
        meets_direct_deposit_criteria? || meets_ach_credit_criteria?
      end

      def meets_direct_deposit_criteria?
        txes.credit.direct_deposit.sum(:amount_in_cents) > DEPOSIT_THRESHOLD
      end

      def meets_ach_credit_criteria?
        txes
          .joins(:transfer)
          .where(transfer: { from_type: 'Counterparty' })
          .where('trans.occurred_at <= ?', 30.days.ago)
          .sum(:amount_in_cents) > DEPOSIT_THRESHOLD
      end

      def txes
        @txes ||= account.trans.real.not_hold
      end
    end
  end
end
