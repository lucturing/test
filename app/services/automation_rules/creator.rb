module AutomationRules
  class Creator
    include AutomationValidations

    attr_reader :automation, :disbursements, :creator, :errors

    def initialize(automation:, disbursements:, creator:)
      @creator = creator
      @automation = automation
      @disbursements = disbursements.map(&:to_h)
      @errors = []
      objectified_disbursements # hydrate state w/ lookups
    end

    def process
      unless creator.id.in?(automation.account.owners.pluck(:id))
        @errors << {
          creator_id: "Must be an owner of the automation's account"
        }
      end
      return false if errors.any?
      validate_limits
      return false if errors.any?

      unless automation_rule.save
        automation_rule
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end

      objectified_disbursements.map do |disb|
        automation_rule.automation_disbursements.create(
          target: disb[:to],
          amount_in_cents: disb[:amount_in_cents],
          transfer_context:
            disb[:transfer_context] || Transfer::DEFAULT_CONTEXT,
          zeta_payee_id: disb[:zeta_payee_id],
          priority: disb[:priority]
        )
      end

      automation_rule.persisted?
    end

    def automation_rule
      @automation_rule ||=
        AutomationRule.new(
          automation: automation,
          automation_cycle: AutomationRule::DEFAULT_AUTOMATION_CYCLE
        )
    end
  end
end
