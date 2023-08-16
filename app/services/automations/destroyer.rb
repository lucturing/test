module Automations
  class Destroyer
    attr_reader :automation, :editor, :errors

    def initialize(automation:, editor: nil)
      @editor = editor
      @automation = automation
      @errors = []
    end

    def process
      return true if automation.deleted?
      archive_rules
      archive_automation
      automation.recurring_item_stream&.unarchive!
      automation.recurring_item_stream&.unpromote!
      automation.automation_instances.upcoming.map(&:run_predictions)
      automation.deleted?
    end

    def archive_rules
      automation
        .automation_rules
        .active
        .map do |rule|
          AutomationRules::Destroyer.new(automation_rule: rule, editor: editor)
            .process
        end
    end

    def archive_automation
      automation.update(deleted_at: Time.current, deleter: editor)
    end
  end
end
