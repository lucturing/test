module Counterparties
  class PlaidBalanceUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        Counterparty.find_by(id: id)&.update_balances
      else
        Counterparty.plaid.active.pluck(:id).map do |id|
          PlaidBalanceUpdaterJob.perform_later(id: id)
        end
      end
    end
  end
end
