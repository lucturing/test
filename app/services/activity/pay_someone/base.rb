module Activity
  module PaySomeone
    class Base < Activity::Base
      include ApplicationHelper

      def payment
        @payment ||=
          if meta['source_type'] == 'transfer'
            Transfer.find_by(id: meta['id'])
          else
            BillPayment.find_by(id: meta['id'])
          end
      end

      def account
        @account ||= payment.account
      end

      def for_pay_someone?
        if payment&.is_a?(Transfer)
          payment&.context == ::PaySomeone::Query::CONTEXT
        else
          payment&.context == ::PaySomeone::Query::BILL_CONTEXT
        end
      end

      def payment_type
        if payment.is_a?(Transfer)
          return 'wire' if payment.wire?
          return 'check' if payment.check?
          'ACH'
        elsif payment.is_a?(BillPayment)
          'check'
        end
      end

      def recipient
        if payment.is_a?(Transfer)
          payment.to.name
        else
          payment.bill_counterparty&.name || payment.bill&.name
        end
      end

      def for_check_issue
        payment_type == 'check' && payment.is_a?(Transfer)
      end

      def amount
        cents_to_dollars_string payment.amount_in_cents
      end

      def process_async
        process
      end
    end
  end
end
