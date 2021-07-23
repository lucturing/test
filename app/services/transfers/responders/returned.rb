module Transfers
  module Responders
    class Returned
      attr_reader :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def process
        record_activity
        reverse_disbursements
      end

      def reverse_disbursements
        disbursed_trans = Tran.where(parent_id: xfer.trans.pluck(:id))
        return unless disbursed_trans.present?

        disbursed_trans.map do |db|
          next unless db.goal && db.goal.active?
          if db.hold_released_at
            Transactions::GoalAdjuster
              .new(tx: db, goal: db.goal)
              .revert(allow_credit: true)
          end
          db.update(
            archived_at: Time.current,
            archived_reason: 'Transfer was returned'
          )
        end
      end

      def record_activity
        case xfer.context
        when PaySomeone::Query::CONTEXT
          ActivityEvent.create(
            user: xfer.creator,
            event: Activity::PaySomeone::Returned::EVENT,
            meta: {
              id: xfer.id,
              source_type: 'transfer'
            }
          )
        else
          ActivityEvent.create(
            user: xfer.creator,
            event: Activity::Transfers::Returned::EVENT,
            meta: {
              id: xfer.id
            }
          )
        end
      end
    end
  end
end
