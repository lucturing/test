module InternalAdjustments
  module AmountAdjusters
    class General < Base
      def process
        # general processing has no adjustments
        return true
      end
    end
  end
end
