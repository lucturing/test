module AccountApplications
  class ReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      User.where(created_at: 6.days.ago..5.days.ago).includes(:email_logs)
        .map do |user|
        next if user.onboarding_status.in? User::ONBOARDING_STATUSES.values
        next if user.account_applications.present? # just in case
        if user.email_logs.where(
             mailer_class: 'AccountApplicationMailer', mailer: 'reminder'
           ).present?
          next
        end
        AccountApplicationMailer.reminder(user).deliver
      end
    end
  end
end
