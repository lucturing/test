module Users
  class WelcomePartTwoJob < ActiveJob::Base
    queue_as :low

    def perform
      Account.where(
        created_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
      ).includes(users: :email_logs).map do |account|
        account.users.map do |user|
          already_received =
            user.email_logs.select do |log|
              log.mailer_class == 'UserMailer' &&
                log.mailer = 'welcome_part_two'
            end.present?
          next if already_received
          UserMailer.welcome_part_two(user: user).deliver
        end
      end
    end
  end
end
