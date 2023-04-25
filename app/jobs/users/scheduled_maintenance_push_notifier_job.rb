module Users
  class ScheduledMaintenancePushNotifierJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil)
      if id
        user = User.find_by(id: id)
        PushNotifications::Creator.new(
          user: user,
          title: 'Scheduled Maintenance Notification',
          body:
            "We'll be performing system maintenance on April 27th from 3-5am ET. There won't be any impact to your cards, direct deposits, incoming deposits, existing transfers or scheduled payments.",
          event: 'schedule_maintenance',
          no_rollup: true,
          priority: 'high',
          meta: {}
        ).create
      else
        AccountOwnership
          .joins(:account)
          .where(
            account: {
              status: 'open',
              close_requested_at: nil,
              closed_at: nil,
              interest_eligible: true
            }
          )
          .distinct(:user_id)
          .pluck(:user_id)
          .map do |id|
            Users::ScheduledMaintenancePushNotifierJob.perform_later(id: id)
          end
      end
    end
  end
end
