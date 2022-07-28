module Accounts
  module Tiers
    class DirectDepositQualifier
      DD_TIER_MINIMUM_IN_CENTS = 1000_00
      DD_TIER_INTEREST_RATE = 0.01

      delegate :occurred_at, :account, :id, :direct_deposit, :credit?, to: :tx

      attr_reader :tx

      def initialize(tx:)
        @tx = tx
        @errors = []
      end

      def process
        return false unless direct_deposit.present? && credit?

        RedisMutex.with_lock("#{self.class}.#{account.id}") do
          return unless qualifies_for_dd_tier?
          return if snapshot.dd_payroll

          snapshot.update(
            dd_payroll: true,
            dd_payroll_set_at: Time.current,
            interest_rate: DD_TIER_INTEREST_RATE
          )
        end
      rescue ActiveRecord::RecordNotUnique,
             PG::UniqueViolation,
             RedisMutex::LockError
        Accounts::Tiers::DirectDepositQualifierJob
          .set(wait_until: 1.minutes.from_now)
          .perform_later(tx_id: tx.id)
      end

      private

      def snapshot
        @snapshot ||=
          MonthlyAccountSnapshot.find_or_initialize_by(
            account: account,
            month: (occurred_at + 1.month).month,
            year: (occurred_at + 1.month).year
          )
      end

      def qualifies_for_dd_tier?
        Tran
          .direct_deposit
          .credit
          .where(
            account: account,
            occurred_at:
              occurred_at.beginning_of_month..occurred_at.end_of_month
          )
          .sum(:amount_in_cents) >= DD_TIER_MINIMUM_IN_CENTS
      end
    end
  end
end
