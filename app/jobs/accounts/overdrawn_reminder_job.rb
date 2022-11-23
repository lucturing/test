module Accounts
  class OverdrawnReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      Account
        .not_demo
        .not_closed
        .not_pending_closure
        .where(consecutive_overdraft_days: [3, 14])
        .map do |account|
          if account.consecutive_overdraft_days == 14
            account.users.map do |user|
              AccountMailer.overdrawn_reminder(user: user, account: account)
                .deliver
            end
            next
          end

          if account.consecutive_overdraft_days == 3
            account.users.map do |user|
              AccountMailer.overdrawn_reminder(user: user, account: account)
                .deliver
            end
          end
        end
    end
  end
end
