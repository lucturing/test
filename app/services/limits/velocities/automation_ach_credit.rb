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
        PaydayInstance
          .not_canceled
          .joins(paycheck_rule: :paycheck)
          .where(process_on: range, paycheck: { account: account })
          .map do |payday_instance|
            payday_instance
              .processable_disbursements
              .select { |d| d['to_type'] == 'Counterparty' }
              .map { |disb| OpenStruct.new(disb) }
              .compact
          end
          .flatten
          .compact
      end
    end
  end
end
