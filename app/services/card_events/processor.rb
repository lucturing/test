module CardEvents
  class Processor
    attr_reader :account, :card_events

    def initialize(account:, card_events:)
      @account = account
      @card_events = card_events
    end

    def process(retry_async: true)
      card_events.each do |card_event|
        next if card_event.message_type.in? CardEvent::STANDALONE_EVENTS

        tx = matched_tx(card_event.trace_id)
        if tx.present?
          card_event
            .update!(
              tran: tx,
              tran_event:
                CardEvents::TranEventMatcher.new(card_event).matched_tran_event
            )
            .tap do
              update_params =
                {
                  card: card_event.card,
                  merchant_location: card_event.merchant_location
                }.merge(
                  {
                    card: tx.card,
                    merchant_location: tx.merchant_location
                  }.compact
                )
              tx.update(update_params)
            end
        elsif tx.blank? && !card_event.denied? && retry_async
          process_async(card_event.id)
          next
        end
      end
    end

    private

    def matched_tx(trace_id)
      account.trans.find_by(external_trace_id: trace_id)
    end

    def process_async(id)
      CardEvents::ProcessorJob
        .set(wait: 10.minutes)
        .perform_later(account_id: account.id, card_event_id: id)
    end
  end
end
