module Accounts
  class StatementSyncJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id
        account = Account.find(account_id)
        Accounts::StatementSync.new(account: account).process
      else
        Accounts::StatementSync.enqueue_all
      end
    end
  end
end
