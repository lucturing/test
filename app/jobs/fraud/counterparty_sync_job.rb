module Fraud
  class CounterpartySyncJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        cp = Counterparty.find_by(id: id)
        Fraud::CounterpartySync.new(counterparty: cp).process if cp
      else
        Fraud::CounterpartySync.enqueue_pending
      end
    end
  end
end
