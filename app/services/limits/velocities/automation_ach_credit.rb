module Limits
  module Velocities
    # ACH credit is when we are crediting the 'to' party - money is coming out of Zeta
    class AutomationAchCredit < Base
      def validate_amount(amount_in_cents:, process_on:)
        internal_validate_amount(
          amount_in_cents: amount_in_cents,
          process_on: process_on,
          limit_type: LimitRestriction::AUTOMATION_ACH_CREDIT_KEY
        )
      end

      def records(range:)
        Transfer
          .where(
            account: account,
            process_on: range,
            limit_type: LimitRestriction::AUTOMATION_ACH_CREDIT_KEY,
            bypass_ach_limit: false
          )
          .not_canceled
          .not_errored
          .where.not(id: ignored_object_ids)
      end
    end
  end
end
