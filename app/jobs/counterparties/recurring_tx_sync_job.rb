module Counterparties
  class RecurringTxSyncJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      cp = Counterparty.find_by(id: id)
      Counterparties::RecurringSync.new(counterparty: cp).process
    end
  end
end
