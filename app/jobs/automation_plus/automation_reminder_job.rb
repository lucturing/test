module AutomationPlus
  class AutomationReminderJob < ActiveJob::Base
    queue_as :low

    def perform(automation_instance_id: nil)
      if automation_instance_id.present?
        automation_instance =
          AutomationInstance.find_by(id: automation_instance_id)
        automation = automation_instance.automation

        automation
          .account
          .team
          .members
          .each do |user|
            # TODO: Should users be able to opt out of these notifications?
            ActivityEvent.create(
              user: user,
              event: Activity::AutomationPlus::AutomationReminder::EVENT,
              meta: {
                async: true,
                automation_instance_id: automation_instance.id,
                team_id: automation.account.team.id
              }
            )
          end
      else
        AutomationInstance
          .pending
          .joins(:automation_rule)
          .where(process_on: Date.current + 1.day)
          .merge(AutomationRule.active)
          .find_each do |automation_instance|
            self.class.perform_later(
              automation_instance_id: automation_instance.id
            )
          end
      end
    end
  end
end
