module CardEvents
  class Processor
    attr_reader :account, :card_events

    def initialize(account:, card_events:)
      @account = account
      @card_events = card_events
    end

    def process
      card_events.each do |card_event|
        card_event.update!(
          tran: matched_tx(card_event.trace_id),
          tran_event:
            CardEvents::TranEventMatcher.new(card_event).matched_tran_event
        )
      end
    end

    private

    def matched_tx(trace_id)
      account.trans.find_by(external_trace_id: trace_id)
    end
  end
end
