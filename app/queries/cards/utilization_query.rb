module Cards
  class UtilizationQuery
    DEFAULT_CARD_LIMIT_IN_CENTS = 250_000

    attr_reader :card

    def initialize(card:)
      @card = card
    end

    def card_limit
      # todo - replace this with real limits from card.limit_restrictions when we have it
      DEFAULT_CARD_LIMIT_IN_CENTS
    end

    def result
      {
        limit_amount_in_cents: card_limit,
        velocity: velocity,
        utilization: utilization,
        remaining_velocity: remaining_velocity
      }
    end

    def velocity_range
      24.hours.ago..Time.current
    end

    # sum of posted card transactions + sum of pendings (things currently under hold)
    def true_velocity
      card
        .account
        .trans
        .where.not(external_trace_id: nil)
        .not_archived
        .where(bank_timestamp: velocity_range)
        .joins(:card_event)
        .where(card_event: { card: card })
        .sum(:amount_in_cents)
    end

    def remaining_velocity
      if true_velocity > 0
        # credit scenario - more refunds than debits
        card_limit
      else
        # debit scenario
        remainder = card_limit - true_velocity.abs
      end
    end

    def utilization
      if true_velocity > 0
        # credit scenario
        0
      else
        # debit scenario
        true_velocity.abs.to_f / card_limit
      end
    end
  end
end
