module Accounts
  class RiskUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        account = Account.find_by(id: id)
        Accounts::RiskUpdater.new(account: account).process
      else
        Accounts::RiskUpdater.enqueue_risk_updaters
      end
    end
  end
end
