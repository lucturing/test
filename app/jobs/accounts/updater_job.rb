module Accounts
  class UpdaterJob < ActiveJob::Base
    queue_as :accounts

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        Accounts::Updater.new(account: account).process if account
      else
        Accounts::Updater.enqueue
      end
    end
  end
end
