module Counterparties
  class PlaidTransactionSyncJob < ActiveJob::Base
    queue_as :low

    def perform(id:, full_set: false)
      cp = Counterparty.find_by(id: id)
      if cp
        Counterparties::PlaidTransactionSync.new(
          counterparty: cp,
          full_set: full_set
        ).process
      end
    end
  end
end
