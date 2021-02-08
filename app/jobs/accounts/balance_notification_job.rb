module Accounts
  class BalanceNotificationJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        BalanceNotifier.new(account: account).process if account
      else
        Account.find_each do |a|
          BalanceNotificationJob.perform_later(account_id: a.id)
        end
      end
    end
  end
end
