module Limits
  module Velocities
    # ACH debit is when we are debiting the 'to' party - money is coming into Zeta
    class AstraAchDebit < Base
      def validate_amount(amount_in_cents:, process_on:)
        if to && to
        # Validate account limits
        internal_validate_amount(
          amount_in_cents:,
          process_on:,
          limit_type: LimitRestriction::ACH_DEBIT_KEY
        )
      end

      def records(range:)
        Transfer
          .where(
            account:,
            process_on: range,
            limit_type: LimitRestriction::ACH_DEBIT_KEY,
            bypass_ach_limit: false
          )
          .not_canceled
          .not_errored
          .where.not(id: ignored_object_ids)
      end
    end
  end
end
