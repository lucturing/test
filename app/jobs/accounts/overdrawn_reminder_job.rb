module Accounts
  class OverdrawnReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      overdrawn_ids =
        Account
          .not_demo
          .not_closed
          .not_pending_closure
          .where(consecutive_overdraft_days: [1, 3, 7, 10, 14])
          .pluck(:id)

      overdrawn_ids.map do |id|
        account = Account.find_by(id: id)
        next if account.blank?

        if account.consecutive_overdraft_days.in?([1, 3, 7, 10, 14])
          account.users.each do |user|
            AccountMailer.overdrawn_reminder(user: user, account: account)
              .deliver
          end
        end
      end
    end
  end
end
