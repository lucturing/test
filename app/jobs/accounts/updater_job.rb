module Accounts
  class UpdaterJob < ActiveJob::Base
    queue_as :accountupdates

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        if account
          Accounts::Updater.new(account: account, force_refresh: true).process
        end
      else
        Accounts::Updater.enqueue
      end
    end
  end
end
