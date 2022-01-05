module Fraud
  class CounterpartySyncJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        cp = Counterparty.find_by(id: id)
        if cp
          # Fraud::CounterpartySync.new(
          #   counterparty: cp,
          #   full_sync: cp.sardine_initially_synced_at.blank?
          # ).process
        end
      else
        Fraud::CounterpartySync.enqueue_pending
      end
    end
  end
end
