module Transfers
  module Responders
    class Errored
      attr_reader :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def process
        case transfer.context
        when PaySomeone::Query::CONTEXT
          ActivityEvent.create(
            user: transfer.creator,
            event: Activity::PaySomeone::Error::EVENT,
            meta: {
              id: transfer.id,
              source_type: 'transfer'
            }
          )
        else
          ActivityEvent.create(
            user: transfer.creator,
            event: Activity::Transfers::Errored::EVENT,
            meta: {
              id: transfer.id
            }
          )
        end
      end
    end
  end
end
