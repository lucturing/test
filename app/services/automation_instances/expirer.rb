module AutomationInstances
  class Expirer
    attr_reader :automation_instance

    def initialize(automation_instance:)
      @automation_instance = automation_instance
    end

    def process
      unless automation_instance.pending? &&
             automation_instance.processed_at.nil? &&
             !automation_trigger_pending_settlement?
        return false
      end

      automation_instance.update(status: AutomationInstance::EXPIRED)
      automation_instance.automation_rule.create_automation_instances
      send_notifications
    end

    def send_notifications
      automation_instance
        .automation
        .account
        .users
        .each do |user|
          ActivityEvent.create(
            event: Activity::AutomationPlus::AutomationFailed::EVENT,
            user:,
            meta: {
              async: true,
              automation_instance_id: automation_instance.id,
              team_id: automation_instance.automation.account.team.id
            }
          )
        end
    end

    def automation_trigger_pending_settlement?
      unless automation_instance.automation.source.is_a?(RecurringTransfer)
        return false
      end

      transfer = AutomationInstances::RecurringTransferLookup.new(
        automation_instance:
      ).result

      return false unless transfer
      return false if transfer.failed?

      if transfer.scheduled_settlement.present?
        Time.current.before?(transfer.scheduled_settlement)
      else
        false
      end
    end
  end
end
