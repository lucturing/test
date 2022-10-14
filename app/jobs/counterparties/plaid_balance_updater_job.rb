module Counterparties
  class PlaidBalanceUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil, realtime: false)
      if id
        cp = Counterparty.find_by(id: id)
        return if cp.blank?

        cp.update_balances(realtime_balances: realtime)
        Fraud::CounterpartySyncJob.set(wait: 5.minutes).perform_later(id: cp.id)
      else
        Counterparty
          .plaid
          .active
          .pluck(:id)
          .map { |id| PlaidBalanceUpdaterJob.perform_later(id: id) }
      end
    end
  end
end
