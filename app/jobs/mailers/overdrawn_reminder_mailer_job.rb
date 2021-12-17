module Mailers
  class OverdrawnReminderMailerJob < ActiveJob::Base
    queue_as :low

    def perform
      Account
        .not_demo
        .not_closed
        .where('last_current_balance < 0')
        .includes(:balance_snapshots)
        .map do |account|
          if overdrawn_for_days(account, 3)
            account.users.map do |user|
              AccountMailer.overdrawn_reminder(user: user).deliver
            end
          end

          if overdrawn_for_days(account, 14)
            account.users.map do |user|
              AccountMailer.overdrawn_reminder(user: user).deliver
            end
          end
        end
    end

    def overdrawn_for_days(account, days)
      days_to_check = days + 1

      snapshots =
        account.balance_snapshots.order(created_at: :desc).first(days_to_check)

      return unless snapshots.count == days_to_check

      snapshots
        .map
        .with_index
        .all? do |snapshot, i|
          if i == days
            snapshot.current_balance > 0
          else
            snapshot.current_balance < 0
          end
        end
    end
  end
end
