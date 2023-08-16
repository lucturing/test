module AutomationInstances
  class DelayNotificationJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        instance = AutomationInstance.find_by(id: id)
        instance
          .automation
          .account
          .team
          .members
          .each do |user|
            ActivityEvent.create(
              event: Activity::AutomationPlus::AutomationDelayed::EVENT,
              user: user,
              meta: {
                async: true,
                automation_instance_id: instance.id,
                team_id: instance.automation.account.team.id
              }
            )
          end
      else
        AutomationInstance
          .pending
          .unprocessed
          .where(process_on: Date.current - 1.day)
          .pluck(:id)
          .map { |id| self.class.perform_later(id: id) }
      end
    end
  end
end
