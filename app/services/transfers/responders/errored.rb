module Transfers
  module Responders
    class Errored
      attr_reader :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def process
        case xfer.context
        when PaySomeone::Query::CONTEXT
          ActivityEvent.create(
            user: xfer.creator,
            event: Activity::PaySomeone::Error::EVENT,
            meta: {
              id: xfer.id,
              source_type: 'transfer'
            }
          )
        else
          ActivityEvent.create(
            user: xfer.creator,
            event: Activity::Transfers::Errored::EVENT,
            meta: {
              id: xfer.id
            }
          )
        end
        AccountLockChecker.new(xfer: xfer).process
        xfer
          .fee_adjustments
          .processable
          .map { |ia| ia.cancel(reason: 'source transfer is in error status') }
      end
    end
  end
end
