module Transfers
  module Responders
    class Cleared
      attr_reader :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def process
        return unless xfer.context == PaySomeone::Query::CONTEXT
        ActivityEvent.create(
          user: xfer.creator,
          event: Activity::PaySomeone::CheckIssue::Cleared::EVENT,
          meta: {
            id: xfer.id,
            source_type: 'transfer'
          }
        )
      end
    end
  end
end
