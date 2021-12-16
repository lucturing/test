module Mailers
  class OverdrawnReminderMailerJob < ActiveJob::Base
    queue_as :low

    def perform
      Account
        .not_demo
        .not_closed
        .where(last_current_balance < 0)
        .includes(:balance_snapshots)
        .map do |account|
          if account
               .balance_snapshots
               .where('current_balance < 0')
               .where(
                 'recorded_at >= ?',
                 3.days.ago.beginning_of_day || 'recorded_at >=?',
                 14.days.ago.beginning_of_day
               )
               .exists?
            account.users.map do |user|
              unless ActivityEvent.where(
                       user: user,
                       event: 'overdrawn_reminder'
                     ).count < 2
                next
                OverdrawnReminder(user: user).deliver
              end
            end
          else
            next
          end
        end
    end
  end
end
