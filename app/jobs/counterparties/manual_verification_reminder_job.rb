module Counterparties
  class ManualVerificationReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      Counterparty
        .active
        .where(
          plaid_verification_status: Counterparty::MANUAL_VERIFICATION_KEY,
          created_at: 1.day.ago.beginning_of_day..1.day.ago.end_of_day
        )
        .map do |cp|
          ActivityEvent.create(
            event: Activity::Counterparties::VerificationReminder::EVENT,
            user: cp.creator,
            meta: {
              id: cp.id
            }
          )
        end
    end
  end
end
