module Users
  class ScheduledMaintenanceEmailNotifierJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil)
      if id
        user = User.find_by(id: id)
        MaintenanceMailer.scheduled_maintenance(user: user).deliver if user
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
            Users::ScheduledMaintenanceEmailNotifierJob.perform_later(id: id)
          end
      end
    end
  end
end
