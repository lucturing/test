module Limits
  module Upserters
    class Card < Base
      def process
        limit_type =
          if obj.physical?
            LimitRestriction::PHYSICAL_CARD_KEY
          elsif obj.virtual?
            LimitRestriction::VIRTUAL_CARD_KEY
          else
            LimitRestriction::PHYSICAL_CARD_KEY # assume physical for any existing miser
          end

        LimitRestriction::CARD_VALID_PERIODS.map do |period|
          lre =
            LimitRestriction.find_by(
              limited_object: obj,
              limit_type: limit_type,
              period: period
            )
          if context == LimitRestriction::RISK_UPDATED_CONTEXT && lre
            update(lre)
          else
            create(limit_type, period)
          end

          obj.reload.limit_restrictions.update_all(
            restricted_mccs:
              Fraud::AccountMccRestrictionUpdater.new(account: obj.account)
                .restricted_mccs
          )
        end
      end
    end
  end
end
