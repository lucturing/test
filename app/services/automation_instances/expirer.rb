module AutomationInstances
  class Expirer
    attr_reader :automation_instance

    def initialize(automation_instance:)
      @automation_instance = automation_instance
    end

    def process
      unless automation_instance.pending? &&
               automation_instance.processed_at.nil?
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
            user: user,
            meta: {
              async: true,
              automation_instance_id: automation_instance.id,
              team_id: automation_instance.automation.account.team.id
            }
          )
        end
    end
  end
end
