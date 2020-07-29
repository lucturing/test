module Users
  class WelcomePartTwoJob < ActiveJob::Base
    queue_as :low

    def perform
      User.where(created_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day)
        .map do |user|
        next unless user.accounts.present?
        if user.email_logs.where(
             mailer_class: 'UserMailer', mailer: 'welcome_part_two'
           ).present?
          next
        end
        UserMailer.welcome_part_two(user: user).deliver
      end
    end
  end
end
