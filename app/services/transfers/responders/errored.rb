module Transfers
  module Responders
    class Errored < Base
      def process
        record_activity
        cancel_pending_fees
        selectively_cancel_recurring
        AccountLockChecker.new(xfer: xfer).process
      end

      private

      def cancel_pending_fees
        xfer
          .fee_adjustments
          .processable
          .map { |ia| ia.cancel(reason: 'source transfer is in error status') }
      end

      def record_activity
        case xfer.context
        when PaySomeone::Query::CONTEXT
          if xfer.creator.is_a?(User)
            xfer
              .account
              .users
              .each do |user|
                ActivityEvent.create(
                  user: user,
                  event: Activity::PaySomeone::Error::EVENT,
                  meta: {
                    id: xfer.id,
                    source_type: 'transfer'
                  }
                )
              end
          end
        else
          if xfer.creator.is_a?(User)
            ActivityEvent.create(
              user: xfer.creator,
              event: Activity::Transfers::Errored::EVENT,
              meta: {
                id: xfer.id
              }
            )
          end
        end
      end
    end
  end
end
