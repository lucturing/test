module AutomationRules
  class Destroyer
    attr_reader :automation_rule, :editor, :errors

    def initialize(automation_rule:, editor: nil)
      @editor = editor
      @automation_rule = automation_rule
      @errors = []
    end

    def process
      automation_rule.update(deleted_at: Time.current, deleter: editor)
      instances = automation_rule.automation_instances.upcoming

      instances
        .find_each { |i| i.update(status: AutomationInstance::CANCELED) }
        .tap do
          SystemLog.create(
            event: 'automation_rule.destroy',
            message: 'Automation rule deleted.',
            source: automation_rule,
            data: {
              editor_id: editor&.id,
              canceled_automation_instance_ids: instances.pluck(:id)
            }
          )
        end
    end
  end
end
