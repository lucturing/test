module Counterparties
  class RiskUpdaterJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil)
      if id
        RiskUpdater.new(counterparty: Counterparty.find(counterparty_id))
          .process
      else
        Counterparty
          .eligible_for_risk_update
          .pluck(:id)
          .map { |cp_id| RiskUpdaterJob.perform_later(id: cp_id) }
      end
    end
  end
end
