module Features
  module Disablers
    class CardsPlus
      attr_reader :owner

      def initialize(owner:)
        @owner = owner
      end

      def process
        return false unless owner.is_a?(Team)
        ## cards dunning
      end
    end
  end
end
