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

        xfer.update(cleared_at: Time.current) # set this to the actual valid date now

        xfer
          .account
          .users
          .each do |user|
            ActivityEvent.create(
              user:,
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
