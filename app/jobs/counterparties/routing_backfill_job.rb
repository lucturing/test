module Counterparties
  class RoutingBackfillJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        cp = Counterparty.find(id)
        return unless cp.external_keys.present? && cp.tp_data
        cp.update(cached_routing_number: cp.tp_data.ach['routing_number'])
      else
        Counterparty
          .where(
            context: 'transfer',
            payment_method: 'ach',
            cached_routing_number: nil
          )
          .pluck(:id)
          .map { |id| RoutingBackfillJob.perform_later(id: id) }
      end
    end
  end
end
