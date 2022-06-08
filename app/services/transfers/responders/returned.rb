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

        disbursed_trans.map do |tx|
          next unless tx.goal && tx.goal.active? && !tx.archived?
          if tx.hold_released_at
            Transactions::SubaccountAdjuster
              .new(tx: tx, subaccount: tx.goal)
              .revert(allow_credit: true)
          end
          tx.update(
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
        AccountLockChecker.new(xfer: xfer).process
      end
    end
  end
end
