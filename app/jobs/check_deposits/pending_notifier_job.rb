module CheckDeposits
  class PendingNotifierJob < ActiveJob::Base
    queue_as :low

    attr_reader :check_deposit

    def perform(check_deposit:)
      if check_deposit.tp_status == 'pending'
        create_activity_event_once(
          "check-deposit-pending-#{check_deposit.id}",
          event_name: Activity::CheckDeposits::Pending::EVENT
        )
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
  end
end
