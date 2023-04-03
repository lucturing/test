module RecurringItemStreams
  module PaycheckQualifiers
    class Base
      attr_reader :trans

      def initialize(trans:)
        @trans = trans.sort_by(&:occurred_at)
      end
    end
  end
end
