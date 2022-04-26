module Accounts
  class UpdaterJob < ActiveJob::Base
    queue_as :urgent

    def perform(account_id: nil)
      return true
      if account_id
        account = Account.find_by(id: account_id)
        if account
          Accounts::Updater.new(account: account).process(force_refresh: true)
        end
      else
        Accounts::Updater.enqueue
      end
    end
  end
end
