module AccountApplications
  class ReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      User.includes(:account_applications).where(
        account_applications: { id: nil }
      ).where(users: { created_at: 6.days.ago..5.days.ago}).map do |user|
        AccountApplicationMailer.reminder(user).deliver
      end
    end
  end
end
