module Accounts
  class BalanceNotificationJob < ActiveJob::Base
    queue_as :accounts

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        return false unless account

        event = if account.raw_balance_data.balance <= 0
          'low_balance_update'
        else
          'balance_update'
        end

        ActivityEvent.create(
          event: event,
          user: account.user,
          meta: { account_id: account_id, balance: account.raw_balance_data.balance }
        )
        else
        Account.where(user_id: User.where(push_balance_updates: true).pluck(:id)).pluck(:id).map do |account_id|
          BalanceNotificationJob.perform_later(account_id: account_id)
        end
      end
    end
  end
end
