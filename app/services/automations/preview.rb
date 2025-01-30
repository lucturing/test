module Automations
  class Preview
    attr_reader :automation_instance, :available_amount_in_cents, :strategy

    delegate :remaining_amount, to: :calculation

    def initialize(automation_instance:,
                   available_amount_in_cents:,
                   strategy: nil)
      @automation_instance = automation_instance
      @available_amount_in_cents = available_amount_in_cents
      @strategy = strategy || automation_instance.automation.disbursement_strategy
    end

    def total_disbursement_amount
      results.sum { |r| r[:recommended_amount] }
    end

    def results
      calculation.disbursement_amounts
    end

    def fallback_amount
      calculation.used_fallback_amount
    end

    private

    def calculation
      @calculation ||=
        case strategy
        when Automation::LUNCH_LADY
          ::AutomationInstances::DisbursementStrategies::Lunchlady.new(
            automation_instance:,
            trigger_tx: OpenStruct.new(amount_in_cents: available_amount_in_cents)
          )
        when Automation::USER_DEFINED
          ::AutomationInstances::DisbursementStrategies::UserDefined.new(
            automation_instance:,
            trigger_tx: OpenStruct.new(amount_in_cents: available_amount_in_cents)
          )
        end
    end
  end
end
