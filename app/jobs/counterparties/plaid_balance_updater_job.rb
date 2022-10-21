module Counterparties
  class PlaidBalanceUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil, realtime: false)
      if id
        cp = Counterparty.find_by(id: id)
        return if cp.blank?

        cp.update_balances(realtime_balances: realtime)
      else
        (
          Counterparty
            .plaid
            .active
            .where(last_balance_updates_at: nil)
            .pluck(:id) +
            Counterparty
              .plaid
              .active
              .where('last_balance_updates_at <= ?', 12.hours.ago)
              .pluck(:id)
        ).map { |id| PlaidBalanceUpdaterJob.perform_later(id: id) }
      end
    end
  end
end
