module AccountApplications
  class ReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      User.where(created_at: 6.days.ago..5.days.ago).map do |user|
        unless user.account_applications.present?
          AccountApplicationMailer.reminder(user).deliver
        end
      end
    end
  end
end
