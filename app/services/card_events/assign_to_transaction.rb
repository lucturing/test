module CardEvents
  class AssignToTransaction
    attr_reader :tx
    delegate :trace, to: :tx
    delegate :card, to: :tx
    def initialize(tx:)
      @tx = tx
    end

    def process
      tx.touch_trace(force: true) if tx.trace.blank?
      location = tx.trace.merchant_location
      card_to_assign = card || Card.find_by(tp_id: tx.tp_card_id)

      update_params =
        {
          card_events: card_events,
          card: card_to_assign,
          merchant_location: location
        }.merge({ merchant_location: tx.merchant_location }.compact)
      tx.update(update_params)
    end

    def card_events
      CardEvent.where(trace_id: tx.external_trace_id)
    end
  end
end
