module Accounts
  class BalanceNotificationJob < ActiveJob::Base
    queue_as :accounts

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        return false unless account

        event =
          if account.raw_balance_data.available_balance <= 0
            'low_balance_update'
          else
            'balance_update'
          end
        account.users.map do |user|
          ActivityEvent.create(
            event: event,
            user: user,
            meta: {
              id: account_id,
              balance: account.raw_balance_data.available_balance
            }
          )
        end
      else
        User.where(push_balance_updates: true).find_each do |user|
          user.accounts.map do |a|
            BalanceNotificationJob.perform_later(account_id: a.id)
          end
        end
      end
    end
  end
end
