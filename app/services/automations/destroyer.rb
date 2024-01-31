module Automations
  class Destroyer
    attr_reader :automation, :editor, :replacement_automation, :errors

    def initialize(automation:, editor: nil, replacement_automation: nil)
      @editor = editor
      @automation = automation
      @replacement_automation = replacement_automation
      @errors = []
    end

    def process
      return true if automation.deleted?
      archive_rules
      archive_automation
      destroy_recurring_transfer_source
      archive_dependent_automations if replacement_automation.blank?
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

    def destroy_recurring_transfer_source
      if automation.source.is_a?(RecurringTransfer)
        RecurringTransfers::Destroyer.new(
          recurring_transfer: automation.source,
          user: editor
        ).process
      end
    end

    def archive_dependent_automations
      automation.child_automations.map do |child_automation|
        Automations::Destroyer.new(automation: child_automation, editor: editor)
          .process
      end
    end
  end
end
