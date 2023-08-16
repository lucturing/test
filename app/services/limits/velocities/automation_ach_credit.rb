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
        AutomationInstance
          .not_canceled
          .joins(automation_rule: :automation)
          .where(process_on: range, automation: { account: account })
          .map do |instance|
            instance
              .processable_disbursements
              .select { |d| d.target_type == 'Counterparty' }
              .compact
          end
          .flatten
          .compact
      end
    end
  end
end
