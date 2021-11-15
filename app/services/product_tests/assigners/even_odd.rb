module ProductTests
  module Assigners
    class EvenOdd
      attr_reader :test, :participant
      def initialize(test:, participant:)
        @test = test
        @participant = participant
      end

      def assign
        participant.product_test_assignments.create!(
          product_test: test,
          variant: variant
        )
      end

      private

      def variant
        test.variants[participant.id % 2]
      end
    end
  end
end
