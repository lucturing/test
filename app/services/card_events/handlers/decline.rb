module CardEvents
  module Handlers
    class Decline
      ELIGIBLE_MESSAGES = []

      attr_reader :card_event

      delegate :card, :decline_reason, :denied?, to: :card_event

      def initialize(card_event:)
        @card_event = card_event
      end

      def process
        return false unless denied?
      end
    end
  end
end
