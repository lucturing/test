module CardEvents
  class AssignToTransaction
    attr_reader :tx
    def initialize(tx:)
      @tx = tx
    end

    def process
      tx.update(card_events: card_events)
      if tx.merchant_location.blank?
        location = card_events.first.merchant_location
        tx.update(merchant_location: location) if location.present?
      end
    end

    def card_events
      CardEvent.where(trace_id: tx.external_trace_id)
    end
  end
end
