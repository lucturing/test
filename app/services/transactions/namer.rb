module Transactions
  class Namer
    DIRECTIONS = {
      incoming: :incoming,
      outgoing: :outgoing,
      internal: :internal
    }.with_indifferent_access

    class << self
      include ApplicationHelper
      def name_from_transfer(from:, to:, direction:, amount_in_cents:)
        if from.class.to_s == 'Account' && to.class.to_s == 'Account'
          "moved #{cents_to_dollars_string amount_in_cents} to Zeta"
        elsif direction == DIRECTIONS[:incoming]
          "added funds to #{to.nickname}"
        elsif direction == DIRECTIONS[:outgoing]
          "sent funds to #{to.nickname}"
        else
          "moved #{cents_to_dollars_string amount_in_cents} to #{to.nickname}"
        end
      end
    end
  end
end
