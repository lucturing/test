module Kyc
  class NotifierJob < ActiveJob::Base
    queue_as :low

    def perform(account_application_id:)
      account_application =
        ::AccountApplication.find_by(id: account_application_id)
      return if account_application.manual_review_mailers_sent_at.present?

      unless account_application.all_kyc_data_present?
        NotifierJob
          .set(wait_until: 2.minutes.from_now)
          .perform_later(account_application_id: account_application_id)
        return
      end

      Kyc::ManualReview::Notifier.new(account_application: account_application)
        .process
    rescue RedisMutex::LockError
      raise SafeJobRetryError, 'Could not obtain lock, will retry'
    end
  end
end
