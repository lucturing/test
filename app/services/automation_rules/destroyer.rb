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
      automation_rule
        .automation_instances
        .upcoming
        .find_each do |automation|
          automation.update(status: AutomationInstance::CANCELED)
        end
    end
  end
end
