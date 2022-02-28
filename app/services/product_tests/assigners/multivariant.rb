module ProductTests
  module Assigners
    class Multivariant
      attr_reader :test, :participant
      def initialize(test:, participant:)
        @test = test
        @participant = participant
      end

      def assign
        participant
          .product_test_assignments
          .create(product_test: test, variant: variant)
          .tap { |success| counter.increment! if success }
      end

      private

      def variant
        index = counter.count % test.variants.length
        test.variants[index]
      end

      def counter
        @counter ||=
          Caching::GlobalCounter.new(
            scope: "ProductTests.Assignment.#{test.name}"
          )
      end
    end
  end
end
