module Transactions
  module Handlers
    class Base
      def log(msg, tx)
        ErrorLog.create(
          source: tx,
          message: msg,
          location: "#{self.class.name}#process"
        )
      end

      def matched_card_event
        return nil unless data.trace_id
        @matched_card_event ||= CardEvent.find_by(trace_id: data.trace_id)
      end

      def matched_transfer
        @matched_transfer ||=
          if data.ach_id
            Transfer.find_by(tp_id: data.ach_id)
          elsif data.book_id
            Transfer.find_by(tp_id: data.book_id)
          elsif data.wire_id
            Transfer.find_by(tp_id: data.wire_id)
          elsif data.check_id
            Transfer.find_by(tp_id: data.check_id)
          else
            nil
          end
      end

      def matched_check
        return nil
        # TODO: When RDC is supported, I believe the check is for tp data's `check_deposit_id` - verify
        # return nil unless data.check_id
        # @matched_check ||=
        #   data.check_id ? CheckDeposit.find_by(tp_id: data.check_id) : nil
      end

      def matched_bill_payment
        return nil unless data.billpay_payment_id
        @matched_bill_payment ||=
          if data.billpay_payment_id
            BillPayment.find_by(tp_id: data.billpay_payment_id)
          else
            nil
          end
      end

      def owner_id
        if matched_transfer.present? && matched_transfer.creator.is_a?(User)
          matched_transfer.creator_id
        elsif matched_card_event.present?
          matched_card_event.user&.id
        elsif matched_check.present?
          matched_check.creator_id
        elsif matched_bill_payment.present? && matched_bill_payment.enrolled?
          matched_bill_payment.creator_id
        end
      end

      # don't match Transfers. They all get run through the Disburser, both
      # direct and multi-disbursement which always spawns a child transaction
      def goal
        if matched_bill_payment && matched_bill_payment&.from.is_a?(Subaccount)
          matched_bill_payment.from
        elsif matched_check && matched_check.to.is_a?(Subaccount)
          matched_check.to
        else
          nil
        end
      end
    end
  end
end
