module Transfers
  module Responders
    class Cleared
      attr_reader :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def process
        unless xfer.context == PaySomeone::Query::CONTEXT &&
                 xfer.creator.is_a?(User)
          return
        end

        xfer
          .account
          .users
          .each do |user|
            ActivityEvent.create(
              user: user,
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
end
