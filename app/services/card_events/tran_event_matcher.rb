module CardEvents
  class TranEventMatcher
    attr_reader :card_event
    delegate :trace_id,
             :message_type,
             :amount_in_cents,
             to: :card_event,
             allow_nil: true

    MAPPING = {
      CardEvent::AUTH_REQUEST => TranEvent::HOLD_KEY,
      CardEvent::INCREMENTAL_AUTH => TranEvent::HOLD_KEY,
      CardEvent::AUTH_REVERSAL => TranEvent::RELEASE_KEY,
      CardEvent::AUTH_CLEAR_REVERSAL => TranEvent::RELEASE_KEY,
      CardEvent::REFUND_AUTH => TranEvent::RELEASE_KEY,
      CardEvent::REFUND_AUTH_REVERSAL => TranEvent::RELEASE_KEY,
      CardEvent::FORCE_CAPTURE => TranEvent::WITHDRAWAL_KEY
    }

    def initialize(card_event)
      @card_event = card_event
    end

    def matched_tran_event
      tran_events.first
    end

    private

    def tran_events
      return [] if tran_event_type.blank?

      @tran_events ||=
        TranEvent.where(trace_id: trace_id, external_type: tran_event_type)
    end

    def tran_event_type
      @tran_event_type ||= auth_capture_type || MAPPING[message_type]
    end

    def auth_capture_type
      unless message_type.in? [CardEvent::AUTH_CAPTURE, CardEvent::AUTH_CLEAR]
        return
      end

      if amount_in_cents.positive?
        TranEvent::DEPOSIT_KEY
      else
        TranEvent::WITHDRAWAL_KEY
      end
    end
  end
end
