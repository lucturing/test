module Risk
  module UserScorer
    class Calculator
      attr_reader :scores

      def initialize(scores:)
        @scores = OpenStruct.new(scores)
      end

      def total
        0
      end
    end
  end
end
