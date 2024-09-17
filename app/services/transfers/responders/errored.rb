module Transfers
  module Responders
    class Errored < Base
      def process
        record_activity
        error_out_bill_payments
        cancel_pending_fees
        selectively_cancel_recurring
        reverse_disbursements
        AccountLockChecker.new(xfer:).process
      end

      private

      def error_out_bill_payments
        return unless xfer.source.is_a?(BillPayment)

        xfer.source.error!
        xfer.source.update(
          error_message: xfer.returned_error_object&.message
        )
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
                  user:,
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
