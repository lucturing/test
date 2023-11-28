module Counterparties
  class DataRecorderJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      cp = Counterparty.find(id)
      d = cp.tp_data
      if d.id && d.ach && d.ach['account_number'].present?
        cp.update(
          encrypted_account_number:
            Fraud::DeterministicHash.new(value: d.ach['account_number'])
              .hashed_value,
          cached_routing_number: d.ach['routing_number']
        )
      end
    end
  end
end
