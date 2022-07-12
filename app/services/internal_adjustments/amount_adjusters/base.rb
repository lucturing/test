module InternalAdjustments
  module AmountAdjusters
    class Base
      attr_reader :ia, :errors

      delegate :source, to: :ia

      def initialize(ia:)
        @ia = ia
        @errors = []
      end

      # this should be overwritten for any custom adjustments
      def process
        return
      end
    end
  end
end
