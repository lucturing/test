module Limits
  module Upserters
    class Card < Base
      def process
        limit_types = [obj.limit_type]
        if obj.physical?
          limit_types << LimitRestriction::PHYSICAL_CARD_ATM_WITHDRAWAL_KEY
        end

        LimitRestriction::CARD_VALID_PERIODS.map do |period|
          limit_types.map do |t|
            lre =
              LimitRestriction.find_by(
                limited_object: obj,
                limit_type: t,
                period: period
              )
            if context == LimitRestriction::RISK_UPDATED_CONTEXT && lre
              update(lre)
            else
              create(t, period)
            end

            unless t == LimitRestriction::PHYSICAL_CARD_ATM_WITHDRAWAL_KEY
              Fraud::AccountMccRestrictionUpdater.new(
                account: obj.account,
                card: obj.reload
              ).process # updates MCCs for one specific card
            end
          end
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
