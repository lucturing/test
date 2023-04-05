module CheckDeposits
  module Responders
    class StatusChangeNotifier
      attr_reader :check_deposit
      delegate :tp_status,
               :no_error_notify?,
               :notifications_sent_at?,
               to: :check_deposit

      def initialize(check_deposit:)
        @check_deposit = check_deposit
      end

      def process
        case tp_status
        when CheckDeposit::PENDING_STATUS
          handle_pending
        when CheckDeposit::SUBMITTED_STATUS
          handle_submitted
        when CheckDeposit::SENT_STATUS
          # users will receive info via TX notifications
          nil
        when CheckDeposit::ERRORED_STATUS
          handle_errored
        when CheckDeposit::RETURNED_STATUS
          handle_returned
        when CheckDeposit::OCR_FAILED_STATUS
          # this needs handled. its a convo w/ @brett
          nil
        else
          nil
        end
      end

      def create_activity_event_once(key_name, event_name:)
        ikey =
          begin
            IdempotencyKey.create(key: key_name, location: self.class.name)
          rescue ActiveRecord::RecordNotUnique
            nil
          end
        if ikey&.persisted?
          ActivityEvent.find_or_create_by(
            user: check_deposit.creator,
            event: event_name,
            meta: {
              id: check_deposit.id
            }
          )
        end
      end

      private

      def handle_pending
        return if notifications_sent_at?

        ::CheckDeposits::PendingNotifierJob
          .set(wait_until: 5.minutes.from_now)
          .perform_later(check_deposit_id: check_deposit.id)
      end

      def handle_submitted
        return if notifications_sent_at?

        create_activity_event_once(
          "check-deposit-submitted-#{check_deposit.id}",
          event_name: Activity::CheckDeposits::Submitted::EVENT
        )

        check_deposit.update(notifications_sent_at: Time.current)
      end

      def handle_errored
        return if no_error_notify?
        create_activity_event_once(
          "check-deposit-error-#{check_deposit.id}",
          event_name: Activity::CheckDeposits::DepositError::EVENT
        )
      end

      def handle_returned
        create_activity_event_once(
          "check-deposit-returned-#{check_deposit.id}",
          event_name: Activity::CheckDeposits::ReturnedError::EVENT
        )
      end
    end
  end
end
