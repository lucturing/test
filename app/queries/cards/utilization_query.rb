module Cards
  class UtilizationQuery
    DEFAULT_CARD_LIMIT_IN_CENTS = 250_000

    attr_reader :card, :base_date, :period

    def initialize(card:, base_date: nil, period: LimitRestriction::PERIOD_DAY)
      @card = card
      @base_date = base_date
      @period = period
    end

    def limit_restriction
      @limit_restriction ||=
        card.limit_restrictions.find_by(period:)
    end

    def real_limit
      limit_restriction&.amount_in_cents
    end

    def card_limit
      real_limit || DEFAULT_CARD_LIMIT_IN_CENTS
    end

    def result
      OpenStruct.new(
        limit_amount_in_cents: card_limit,
        velocity:,
        utilization:,
        remaining_velocity:,
        actual_limit_amount_in_cents: real_limit
      )
    end

    def velocity_range
      if base_date
        end_date = period == LimitRestriction::PERIOD_DAY ? base_date : base_date + 1.month
        Banks::Zeta.start_of_business_on(base_date)..Banks::Zeta.end_of_business_on(end_date)
      elsif period == LimitRestriction::PERIOD_DAY
        Banks::Zeta.todays_start_of_business..Banks::Zeta.todays_start_of_business
      else
        Banks::Zeta.todays_start_of_business..Banks::Zeta.end_of_business_on(1.month.from_now.to_date)
      end
    end

    # absolute value sum of pending and posted card transactions
    def velocity
      @velocity ||=
        card
        .trans
        .not_archived
        .where(bank_timestamp: velocity_range)
        .sum('abs(amount_in_cents)')
    end

    def remaining_velocity
      card_limit - velocity.abs
    end

    def utilization
      if card_limit.zero?
        0
      else
        velocity.abs.to_f / card_limit
      end
    end
  end
end
