module Counterparties
  class PlaidTransactionSyncJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      cp = Counterparty.find_by(id: id)
      Counterparties::PlaidTransactionSync.new(counterparty: cp).process if cp
    end
  end
end
