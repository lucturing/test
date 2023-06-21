module Limits
  module Finders
    module Calculators
      class Mrdc
        attr_reader :period, :obj

        def initialize(period:, obj:)
          @obj = obj
          @period = period
        end

        def amount_in_cents
          amt =
            (obj.rolling_avg_available_amount_in_cents.to_i * multiplier).to_i
          if period == LimitRestriction::PERIOD_DAY
            [CheckDeposit::MAX_BANK_AMOUNT_IN_CENTS, amt].min
          else
            amt
          end
        end

        def multiplier
          case period
          when LimitRestriction::PERIOD_DAY
            1
          when LimitRestriction::PERIOD_WEEK
            2
          when LimitRestriction::PERIOD_MONTH
            4
          end
        end
      end
    end
  end
end
