module Cards
  class UserLimitEditor
    include ApplicationHelper
    attr_reader :card, :errors

    def initialize(card:)
      @card = card
      @errors = []
    end

    def max_daily_limit
      Limits::BankLimitFinder.amount_for(
        obj: card,
        limit_type: LimitRestriction::VIRTUAL_CARD_KEY,
        period: LimitRestriction::PERIOD_DAY
      )
    end

    def default_monthly_limit
      # not all months have 31 days, so that makes it an effective max
      max_daily_limit * 31
    end

    def reset(period:)
      if card.admin_frozen?
        @errors << { card: 'This card cannot be edited at this time.' }
        return false
      end

      limit_restriction =
        card.limit_restrictions.find_by(
          period:,
          limit_type: card.limit_type
        )
      return unless limit_restriction

      if limit_restriction.admin_overrider_id
        @errors << {
          card: 'Please contact your Concierge to reset the limit on this card.'
        }
        return
      end

      if period == LimitRestriction::PERIOD_MONTH
        limit_restriction.update(
          user_set_limit_at: nil,
          amount_in_cents: default_monthly_limit
        )
        SystemLog.create(
          context: 'info',
          event: 'user_limit_restriction_override',
          message: 'User reset monthly limit restriction',
          source: limit_restriction,
          data: {
            amount_in_cents: default_monthly_limit,
            period:
          }
        )
      else
        limit_restriction.update(user_set_limit_at: nil)
        Limits::Upserter.new(
          limited_object: card,
          context: LimitRestriction::RISK_UPDATED_CONTEXT
        ).process
      end
    end

    def update(period:, amount_in_cents:)
      if amount_in_cents < 0
        @errors << { amount_in_cents: 'A limit cannot be negative.' }
        return
      end

      if card.admin_frozen?
        @errors << { card: 'This card cannot be edited at this time.' }
        return false
      end

      unless card.account.team.feature_enabled?(TeamFeature::CARDS_PLUS)
        @errors << {
          card: 'Only Zeta+ subscribers are allowed to edit their card limits.'
        }
        return false
      end

      if period == LimitRestriction::PERIOD_DAY && (amount_in_cents > max_daily_limit)
        @errors << {
          amount_in_cents:
            "This would exceed your maximum daily limit of #{
              cents_to_dollars_string(
                max_daily_limit
              )}."
        }
        return false
      end

      limit_restriction =
        card.limit_restrictions.find_by(
          period:,
          limit_type: card.limit_type
        )

      if !limit_restriction && period == LimitRestriction::PERIOD_MONTH
        limit_restriction =
          card.limit_restrictions.create(
            period:,
            limit_type: card.limit_type,
            amount_in_cents:,
            user_set_limit_at: Time.current
          )
        SystemLog.create(
          context: 'info',
          event: 'user_limit_restriction_override',
          message: 'User override of a limit restriction',
          source: limit_restriction,
          data: {
            amount_in_cents:,
            period:
          }
        )
        return true
      end

      if limit_restriction.admin_overrider_id &&
         limit_restriction.amount_in_cents < amount_in_cents
        @errors << {
          card: 'Please contact your Concierge to reset the limit on this card.'
        }
        return
      end

      if limit_restriction.update(
        amount_in_cents:,
        user_set_limit_at: Time.current
      )
        SystemLog.create(
          context: 'info',
          event: 'user_limit_restriction_override',
          message: 'User override of a limit restriction',
          source: limit_restriction,
          data: {
            amount_in_cents:,
            period:
          }
        )

        # If the card is not already marked as a Cards+ card, mark it now
        card.update(cards_plus: true) unless card.cards_plus?

        true
      else
        false
      end
    end
  end
end
