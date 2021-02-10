module AccountApplications
  class ReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      User.where(created_at: 6.days.ago..5.days.ago).map do |user|
        next if user.onboarding_status.in? User::ONBOARDING_STATUSES.values
        next if user.account_applications.present? # just in case
        if user.email_logs.where(
             user: user,
             mailer_class: 'AccountApplicationMailer',
             mailer: 'reminder'
           ).present?
          next
        end
        puts 'mailer'
        AccountApplicationMailer.reminder(user).deliver
      end

      User.where(created_at: 2.days.ago, tp_id: nil).map do |user|
        AccountApplicationMailer.first_reminder(user).deliver
      end
    end
  end
end
