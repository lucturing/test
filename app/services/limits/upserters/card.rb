module Limits
  module Upserters
    class Card < Base
      def process
        LimitRestriction::CARD_VALID_PERIODS.map do |period|
          lre =
            LimitRestriction.find_by(
              limited_object: obj,
              limit_type: obj.limit_type,
              period: period
            )
          if context == LimitRestriction::RISK_UPDATED_CONTEXT && lre
            update(lre)
          else
            create(obj.limit_type, period)
          end

          obj
            .reload
            .limit_restrictions
            .where(period: LimitRestriction::CARD_VALID_PERIODS)
            .update_all(
              restricted_mccs:
                Fraud::AccountMccRestrictionUpdater.new(account: obj.account)
                  .restricted_mccs
            )
        end

        # If the card has a monthly limit set by the user thats been cleared, ensure its set to the correct numbers.
        monthly =
          LimitRestriction.find_by(
            limited_object: obj,
            limit_type: obj.limit_type,
            period: LimitRestriction::PERIOD_MONTH
          )
        if monthly && monthly.user_set_limit_at.nil?
          editor = Cards::UserLimitEditor.new(card: obj)
          monthly.update(amount_in_cents: editor.default_monthly_limit)
        end
      end
    end
  end
end
