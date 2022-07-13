module CheckDeposits
  class PendingNotifierJob < ActiveJob::Base
    queue_as :low

    def perform(check_deposit:)
      if check_deposit.tp_status == 'pending'
        create_activity_event_once(
          "check-deposit-pending-#{check_deposit.id}",
          event_name: Activity::CheckDeposits::Pending::EVENT,
          check_deposit: check_deposit
        )
      end
    end

    def create_activity_event_once(key_name, event_name:, check_deposit:)
      ikey =
        begin
          IdempotencyKey.create(key: key_name, location: self.class.name)
        rescue ActiveRecord::RecordNotUnique
          nil
        end
      if ikey&.persisted?
        binding.pry
        ActivityEvent.find_or_create_by(
          user: check_deposit.creator,
          event: event_name,
          meta: {
            id: check_deposit.id
          }
        )
      end
    end
  end
end
