module Limits
  module Overrides
    class VirtualCard
      INITIAL_VIRTUAL_CARD_LIMIT = 0
      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def amount_in_cents
        INITIAL_VIRTUAL_CARD_LIMIT
      end

      def applicable?
        return false if account.first_direct_deposit_at?
        if account.initially_funded_at? &&
             account.initially_funded_at <= 24.hours.ago
          return false
        end

        true
      end
    end
  end
end
