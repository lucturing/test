module Limits
  module Upserters
    class Account < Base
      def process(limit_types: LimitRestriction::LIMITED_LIMIT_TYPES)
        limit_types.map do |type|
          LimitRestriction::VALID_PERIODS.map do |period|
            lre =
              LimitRestriction.find_by(
                limited_object: obj,
                limit_type: type,
                period: period
              )
            if context == LimitRestriction::RISK_UPDATED_CONTEXT && lre
              update(lre)
            else
              create(type, period)
            end
          end
        end
      end
    end
  end
end
