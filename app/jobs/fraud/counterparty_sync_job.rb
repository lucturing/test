module Fraud
  class CounterpartySyncJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      cp = Counterparty.find_by(id: id)
      Fraud::CounterpartySync.new(counterparty: cp).process if cp
    end
  end
end
