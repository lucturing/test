module Accounts
  class AccountCloseWarningJob < ActiveJob::Base
    queue_as :low

    def perform
      Account.not_demo.where(last_current_balance: 0, status: 'open').where(
        'created_at <= ?',
        70.days.ago.beginning_of_day
      ).includes(:balance_snapshots).map do |account|
        if account.balance_snapshots.where(
             'recorded_at >= ?',
             70.days.ago.beginning_of_day
           ).distinct(:current_balance).sum(:current_balance) != 0
          next
        end
        account.users.map do |user|
          if ActivityEvent.where(user: user, event: 'low_balance_close_warning')
               .where('created_at >= ?', 70.days.ago.beginning_of_day).exists?
            next
          end
          ActivityEvent.create(
            user: user,
            event: 'low_balance_close_warning',
            meta: { id: account.id },
            async: true
          )
        end
      end
    end
  end
end
