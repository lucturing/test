module Transfers
  module Responders
    class Refunded
      attr_reader :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def process
        return unless xfer.context == PaySomeone::Query::CONTEXT

        xfer
          .account
          .users
          .each do |user|
            case xfer.status
            # when 'stop_payment' # not yet supported
            when 'expired'
              ActivityEvent.create(
                user: xfer.creator,
                event: Activity::PaySomeone::CheckIssue::Expired::EVENT,
                meta: {
                  id: xfer.id,
                  source_type: 'transfer'
                }
              )
            when 'dishonored'
              ActivityEvent.create(
                user: xfer.creator,
                event: Activity::PaySomeone::CheckIssue::Dishonored::EVENT,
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
end
