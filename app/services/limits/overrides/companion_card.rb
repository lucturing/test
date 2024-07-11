module Limits
  module Overrides
    class CompanionCard
      COMPANION_ATM_WITHDRAWAL_LIMIT_IN_CENTS = 0
      INITIAL_COMPANION_CARD_LIMIT = 1000_00

      attr_reader :card, :limit_type

      def initialize(card:, limit_type:)
        @card = card
        @limit_type = limit_type
      end

      def amount_in_cents
        if limit_type == LimitRestriction::PHYSICAL_CARD_ATM_WITHDRAWAL_KEY
          COMPANION_ATM_WITHDRAWAL_LIMIT_IN_CENTS
        else
          INITIAL_COMPANION_CARD_LIMIT
        end
      end

      def applicable?
        card.companion?
      end
    end
  end
end
