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
        child_disbursements = Tran.where(parent_id: xfer.trans.pluck(:id))
        return unless child_disbursements.present?

        child_disbursements.map do |db|
          next unless db.goal && db.goal.active?
          if db.holds_released_at
            Transactions::GoalAdjuster
              .new(tx: db, goal: db.goal)
              .revert(allow_credit: true)
          else
            db.destroy
          end
        end
      end

      def record_activity
        case transfer.context
        when PaySomeone::Query::CONTEXT
          ActivityEvent.create(
            user: transfer.creator,
            event: Activity::PaySomeone::Returned::EVENT,
            meta: {
              id: transfer.id,
              source_type: 'transfer'
            }
          )
        else
          ActivityEvent.create(
            user: transfer.creator,
            event: Activity::Transfers::Returned::EVENT,
            meta: {
              id: transfer.id
            }
          )
        end
      end
    end
  end
end
