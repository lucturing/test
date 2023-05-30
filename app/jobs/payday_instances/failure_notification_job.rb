module PaydayInstances
  class FailureNotificationJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        payday_instance = PaydayInstance.find_by(id: id)
        payday_instance
          .paycheck
          .account
          .team
          .members
          .each do |user|
            ActivityEvent.create(
              event: Activity::AutomationPlus::PaydayFailed::EVENT,
              user: user,
              meta: {
                async: true,
                payday_id: payday_instance.id,
                team_id: payday_instance.paycheck.account.team.id
              }
            )
          end
      else
        PaydayInstance
          .pending
          .unprocessed
          .where(process_on: Date.current - 1.day)
          .pluck(:id)
          .map { |id| self.class.perform_later(id: id) }
      end
    end
  end
end
