module Accounts
  class RiskUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        account = Account.find_by(id: id)
        Accounts::RiskUpdater.new(account: account).process
      else
        Accounts::RiskUpdater.enqueue
      end
    end
  end
end
