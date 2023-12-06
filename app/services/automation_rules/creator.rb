module AutomationRules
  class Creator
    include AutomationValidations

    attr_reader :automation,
                :disbursements,
                :creator,
                :automation_id_to_replace,
                :errors

    def initialize(
      automation:,
      disbursements:,
      creator:,
      automation_id_to_replace: nil
    )
      @creator = creator
      @automation = automation
      @disbursements = disbursements.map(&:to_h)
      @automation_id_to_replace = automation_id_to_replace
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

      update_dependent_automations if old_automation.present?

      automation_rule.persisted?
    end

    def automation_rule
      @automation_rule ||=
        AutomationRule.new(
          automation: automation,
          automation_cycle: AutomationRule::DEFAULT_AUTOMATION_CYCLE
        )
    end

    def old_automation
      @old_automation ||= Automation.find_by(id: automation_id_to_replace)
    end

    def update_dependent_automations
      old_automation.child_automations.map do |child_automation|
        original_source = child_automation.source
        replacement_source =
          automation.automation_rule_disbursements.find_by(
            target: child_automation.account
          )

        if replacement_source.blank?
          ErrorLog.create(
            message:
              'Could not find replacement source for child automation; archiving',
            location: "#{self.class.name}#process",
            source: child_automation,
            data: {
              original_source_id: original_source.id,
              original_source_type: original_source.class.name,
              original_automation_id: old_automation.id,
              replacement_automation_id: automation.id,
              child_automation_id: child_automation.id
            }
          )
          Automations::Destroyer.new(
            automation: child_automation,
            editor: editor
          ).process
        else
          # TODO ENG-5518: Handle schedule update; will likely need to use Automation Creator
          # rather than just updating source
          child_automation.update(source: replacement_source)
        end
      end
    end
  end
end
