module Users
  class DirectDepositReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      Account
        .where(
          initially_funded_at:
            7.days.ago.beginning_of_day..7.days.ago.end_of_day
        )
        .includes(:users)
        .each do |account|
          ActivityEvent.create(
            account.users.map do |user|
              {
                user: user,
                event: Activity::Accounts::DirectDepositReminder::EVENT,
                meta: {
                  async: true,
                  id: account.id
                }
              }
            end
          )
        end
    end
  end
end
