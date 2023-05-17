module Activity
  module Bills
    class Skipped < Activity::Base
      include ApplicationHelper
      EVENT = 'bill_skipped'

      def bill_payment
        @bill_payment ||= BillPayment.find_by(id: meta['id'])
      end

      def payee
        bill_payment&.bill
      end

      def process
        unless (bill_payment&.canceled? || bill_payment&.skipped?) &&
                 payee&.name.present?
          return
        end

        title = "#{payee.name} bill skipped"
        alert_body =
          "#{skipper.first_name} skipped your #{
            payee.name
          } bill due on #{bill_payment.due_date.to_fs(:month_and_day)}."

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: alert_body,
            event: EVENT,
            source: bill_payment&.bill,
            meta: meta.merge(grouping: 'bills'),
            team: payee.account&.team
          )
      end

      def process_async
        process
      end

      def skipper
        bill_payment.skipped_by || bill_payment.canceler
      end
    end
  end
end
