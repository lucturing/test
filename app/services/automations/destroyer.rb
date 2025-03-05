module Automations
  class Destroyer
    attr_reader :automation, :editor, :replacement_automation, :errors

    delegate :account, to: :automation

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
      automation.source&.unarchive! if automation.source.is_a?(PaycheckStream)
      automation.automation_instances.upcoming.map(&:run_predictions)
      if automation.deleted?
        automation.account.users.each do |user|
          user.update_bill_reserve_onboarding_status(automation.account)
        end
      end
    ensure
      account.instrument_update
      record_system_log
    end

    def archive_rules
      automation
        .automation_rules
        .active
        .map do |rule|
          AutomationRules::Destroyer.new(automation_rule: rule, editor:)
                                    .process
        end
    end

    def archive_automation
      automation.update(deleted_at: Time.current, deleter: editor)
    end

    def destroy_recurring_transfer_source
      return unless automation.source.is_a?(RecurringTransfer)

      RecurringTransfers::Destroyer.new(
        recurring_transfer: automation.source,
        user: editor
      ).process
    end

    def archive_dependent_automations
      automation.child_automations.map do |child_automation|
        Automations::Destroyer.new(automation: child_automation, editor:)
                              .process
      end
    end

    def record_system_log
      SystemLog.create(
        event: 'automation.destroy',
        message: 'Automation deleted.',
        source: automation,
        data: {
          editor_id: editor&.id,
          replacement_automation_id: replacement_automation&.id
        }
      )
    end
  end
end
