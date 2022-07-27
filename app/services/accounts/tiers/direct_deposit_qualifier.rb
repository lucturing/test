module Tiers
  class DirectDepositQualifier
    DD_TIER_MINIMUM = 999
    DD_TIER_INTEREST_RATE = 1.00

    attr_reader :tx

    def initialize(tx:)
      @tx = tx
      @errors = []
    end

    def snapshot
      @snapshot =
        MonthlyAccountSnapshot.find_or_initialize_by(
          account: tx.account,
          month: (tx.occured_at + 1.month).month,
          year: (tx.occured_at + 1.month).year
        )
    end

    def process
      RedisMutex.with_lock(
        "Accounts::Tiers::DirectDepositQualifier.#{tx.id}"
      ) do
        return false unless tx.direct_deposit.present?

        if qualifies_for_dd_tier?
          begin
            snapshot.update(
              dd_payroll: true,
              dd_payroll_set_at: Time.current,
              interest_rate: DD_TIER_INTEREST_RATE
            )
          rescue RedisMutex::LockError, ActiveRecord::RecordNotUnique
            @errors << {
              field: 'direct_deposit_qualifier',
              error: "cannot currently be run on transaction #{tx.id}"
            }
            return nil
          end
        end
      end
    end

    def qualifies_for_dd_tier?
      Tran
        .where(
          account: tx.account,
          occurred_at:
            tx.occured_at.beginning_of_month..tx.ocured_at.end_of_month
        )
        .sum(:amount_in_cents > DD_TIER_MINIMUM)
    end
  end
end
