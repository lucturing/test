module Limits
  module Velocities
    # ACH debit is when we are debiting the 'to' party - money is coming into Zeta
    class AstraAchCredit < Base
      def validate_amount(amount_in_cents:, process_on:)
        internal_validate_amount(
          amount_in_cents: amount_in_cents,
          process_on: process_on,
          limit_type: LimitRestriction::ASTRA_ACH_DEBIT_KEY
        )
      end

      def records(range:)
        Transfer
          .where(
            account: account,
            process_on: range,
            limit_type: LimitRestriction::ASTRA_ACH_DEBIT_KEY,
            bypass_ach_limit: false
          )
          .not_canceled
          .not_errored
          .where.not(id: ignored_object_ids)
      end
    end
  end
end
