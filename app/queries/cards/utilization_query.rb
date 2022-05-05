module Cards
  class UtilizationQuery
    DEFAULT_CARD_LIMIT_IN_CENTS = 2500_00

    attr_reader :card

    def initialize(card:)
      @card = card
    end

    def limit_restriction
      @limit_restriction ||=
        card.limit_restrictions.find_by(period: LimitRestriction::PERIOD_DAY)
    end

    def real_limit
      limit_restriction&.amount_in_cents
    end

    def card_limit
      if ENV.fetch('CARD_LIMIT_RESTRICTIONS', false)
        real_limit || DEFAULT_CARD_LIMIT_IN_CENTS
      else
        DEFAULT_CARD_LIMIT_IN_CENTS
      end
    end

    def result
      OpenStruct.new(
        limit_amount_in_cents: card_limit,
        velocity: velocity,
        utilization: utilization,
        remaining_velocity: remaining_velocity,
        actual_limit_amount_in_cents: real_limit
      )
    end

    def velocity_range
      24.hours.ago..Time.current
    end

    # sum of posted card transactions + sum of pendings (things currently under hold)
    def velocity
      @velocity ||=
        card
          .account
          .trans
          .where.not(external_trace_id: nil)
          .not_archived
          .where(bank_timestamp: velocity_range)
          .joins(:card_events)
          .where(card_events: { card: card })
          .distinct(:id)
          .sum(:amount_in_cents)
    end

    def remaining_velocity
      if velocity > 0
        # credit scenario - more refunds than debits
        card_limit
      else
        # debit scenario
        remainder = card_limit - velocity.abs
      end
    end

    def utilization
      if velocity > 0
        # credit scenario
        0
      elsif card_limit.zero?
        0
      else
        # debit scenario
        velocity.abs.to_f / card_limit
      end
    end
  end
end
