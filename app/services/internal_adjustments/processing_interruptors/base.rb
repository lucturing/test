module InternalAdjustments
  module ProcessingInterruptors
    class Base
      attr_reader :ia, :errors

      delegate :source, to: :ia

      def initialize(ia:)
        @ia = ia
        @errors = []
        validate_baseline
      end

      def validate_baseline
        if ia.in_processing? || ia.completed_processing?
          @errors << { ia: 'Has already been processed' }
          return nil
        end

        if ia.canceled?
          @errors << { ia: 'Was previously canceled' }
          return nil
        end
      end

      # this should be overwritten for any custom interruption
      def process
        return
      end
    end
  end
end
