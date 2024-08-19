module AutomationPlus
  class AutomationReminderJob < ActiveJob::Base
    queue_as :low

    def perform(automation_instance_id: nil)
      if automation_instance_id.present?
        automation_instance =
          AutomationInstance.find_by(id: automation_instance_id)

        RedisMutex.with_lock("automation_instance.#{automation_instance.id}.notifications") do
          return if automation_instance.reload.notifications_sent_at?

          automation_instance.update(notifications_sent_at: Time.current)
          automation = automation_instance.automation

          automation
            .account
            .team
            .members
            .each do |user|
              # TODO: Should users be able to opt out of these notifications?
              ActivityEvent.create(
                user:,
                event: Activity::AutomationPlus::AutomationReminder::EVENT,
                meta: {
                  async: true,
                  automation_instance_id: automation_instance.id,
                  team_id: automation.account.team.id
                }
              )
            end
        end
      else
        AutomationInstance
          .pending
          .not_notified
          .where(process_on: Date.current + 1.day)
          .joins(:automation_rule)
          .merge(AutomationRule.active)
          .find_each do |automation_instance|
            self.class.perform_later(
              automation_instance_id: automation_instance.id
            )
          end
      end
    rescue RedisMutex::LockError
      nil
    end
  end
end
