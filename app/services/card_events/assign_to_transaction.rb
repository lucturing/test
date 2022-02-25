module CardEvents
  class AssignToTransaction
    attr_reader :tx
    def initialize(tx:)
      @tx = tx
    end

    def process
      tx.update(card_events: card_events)
    end

    def card_events
      CardEvent.where(trace_id: tx.external_trace_id)
    end
  end
end
