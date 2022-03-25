module CardEvents
  class AssignToTransaction
    attr_reader :tx
    def initialize(tx:)
      @tx = tx
    end

    def process
      location = card_events.map(&:merchant_location).compact.first
      card = card_events.map(&:card).compact.first

      update_params =
        {
          card_events: card_events,
          card: card,
          merchant_location: location
        }.merge(
          { card: tx.card, merchant_location: tx.merchant_location }.compact
        )
      tx.update(update_params)
    end

    def card_events
      CardEvent.where(trace_id: tx.external_trace_id)
    end
  end
end
