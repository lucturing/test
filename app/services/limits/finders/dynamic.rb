module Limits
  module Finders
    class Dynamic
      attr_reader :limit_type, :period, :obj

      def initialize(obj:, limit_type:, period:)
        @obj = obj
        @limit_type = limit_type
        @period = period
      end

      def amount_in_cents
        unless limit_type == LimitRestriction::MRDC_KEY
          return BankLimitFinder::LimitNotFoundError
        end
        Calculators::Mrdc.new(period: period, obj: obj).amount_in_cents
      end
    end
  end
end
