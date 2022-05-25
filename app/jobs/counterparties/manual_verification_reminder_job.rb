module Counterparties
  class ManualVerificationReminderJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      cp = Counterparty.find_by(id: id)
      unless cp&.plaid_verification_status ==
               Counterparty::MANUAL_VERIFICATION_KEY
        return
      end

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
