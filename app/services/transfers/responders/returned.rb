module Transfers
  module Responders
    class Returned < Base
      def process
        record_activity
        reverse_disbursements
        selectively_cancel_recurring
      end

      def reverse_disbursements
        disbursed_trans = Tran.where(parent_id: xfer.trans.pluck(:id))
        return unless disbursed_trans.present?

        disbursed_trans.map do |tx|
          next unless tx.subaccount && tx.subaccount.active? && !tx.archived?

          if tx.hold_released_at
            Transactions::SubaccountAdjuster.new(
              tx:,
              subaccount: tx.subaccount
            ).revert
          end
          tx.update(
            scheduled_settlement_at: nil,
            archived_at: Time.current,
            archived_reason: 'Transfer was returned'
          )
        end
      end

      def record_activity
        case xfer.context
        when PaySomeone::Query::CONTEXT
          xfer
            .account
            .users
            .each do |user|
              ActivityEvent.create(
                user:,
                event: Activity::PaySomeone::Returned::EVENT,
                meta: {
                  id: xfer.id,
                  source_type: 'transfer'
                }
              )
            end
        else
          ActivityEvent.create(
            user: xfer.creator,
            event: Activity::Transfers::Returned::EVENT,
            meta: {
              id: xfer.id
            }
          )
        end

        AccountLockChecker.new(xfer:).process
      end
    end
  end
end
