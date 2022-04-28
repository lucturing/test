module PaySomeone
  class ReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      transfers_by_creator =
        Transfer
          .from_bill_payment
          .paysomeone
          .where(reminder_sent_at: nil)
          .where(process_on: Date.current + 1.day)
          .group(:creator_id)
    end
  end
end
