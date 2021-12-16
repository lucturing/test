module Transactions
  class Namer
    DIRECTIONS = {
      incoming: :incoming,
      outgoing: :outgoing,
      internal: :internal
    }.with_indifferent_access

    class << self
      include ApplicationHelper
      def name_from_transfer(
        from:,
        to:,
        direction:,
        amount_in_cents:,
        status: nil
      )
        if from.class.to_s == 'Account' && to.class.to_s == 'Account'
          "moved #{cents_to_dollars_string amount_in_cents} to Zeta"
        elsif direction == DIRECTIONS[:incoming]
          if for_check?([from, to])
            case status
            when 'expired'
              "Expired check — #{from.nickname}"
            when 'dishonored'
              "Dishonored check — #{from.nickname}"
            else
              "Refunded check — #{from.nickname}"
            end
          else
            "added funds to #{to.nickname}"
          end
        elsif direction == DIRECTIONS[:outgoing]
          if for_check?([from, to])
            "sent check to #{to.nickname}"
          else
            "sent funds to #{to.nickname}"
          end
        else
          "moved #{cents_to_dollars_string amount_in_cents} to #{to.nickname}"
        end
      end

      def for_check?(parties)
        parties.any? { |p| p.is_a?(Counterparty) && p.check? }
      end
    end
  end
end
