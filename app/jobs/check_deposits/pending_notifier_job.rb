module CheckDeposits
  class PendingNotifierJob < ActiveJob::Base
    queue_as :low

    def perform(check_deposit:)
      if check_deposit.tp_status == 'pending'
        CheckDeposits::Responders::StatusChangeNotifier
          .new(check_deposit: check_deposit)
          .create_activity_event_once(
            "check-deposit-pending-#{check_deposit.id}",
            event_name: Activity::CheckDeposits::Pending::EVENT
          )
      end
    end
  end
end
