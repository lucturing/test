module AutomationPlus
  class PaycheckReminderJob < ActiveJob::Base
    queue_as :low

    def perform(payday_id: nil)
      if payday_id.present?
        payday = PaydayInstance.find_by(id: payday_id)
        paycheck = payday.paycheck

        paycheck
          .account
          .team
          .members
          .each do |user|
            # TODO: Should users be able to opt out of these notifications?
            ActivityEvent.create(
              user: user,
              event: Activity::AutomationPlus::PaydayReminder::EVENT,
              meta: {
                async: true,
                payday_id: payday.id,
                team_id: paycheck.account.team.id
              }
            )
          end
      else
        PaydayInstance
          .pending
          .joins(:paycheck_rule)
          .where(process_on: Date.current + 1.day)
          .merge(PaycheckRule.active)
          .find_each { |payday| self.class.perform_later(payday_id: payday.id) }
      end
    end
  end
end
