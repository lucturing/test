module InternalAdjustments
  module ProcessingInterruptors
    class General < Base
      def process
        # general processing has no interruptions
        return true
      end
    end
  end
end
