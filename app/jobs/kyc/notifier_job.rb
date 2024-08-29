module Kyc
  class NotifierJob < ActiveJob::Base
    queue_as :low

    def perform(account_application_id:)
      account_application =
        ::AccountApplication.find_by(id: account_application_id)
      return false if account_application.archived?
      return if account_application.manual_review_mailers_sent_at.present?

      unless account_application.all_kyc_data_present?
        return if account_application.created_at.before?(3.months.ago)
        NotifierJob
          .set(wait_until: 2.minutes.from_now)
          .perform_later(account_application_id:)
        return
      end

      if account_application.companion?
        Kyc::ManualReview::CompanionNotifier.new(
          account_application:
        ).process
      elsif account_application.additional?
        Kyc::ManualReview::AdditionalOwnerNotifier.new(
          account_application:
        ).process
      else
        Kyc::ManualReview::Notifier.new(
          account_application:
        ).process
      end
    rescue RedisMutex::LockError
      raise SafeJobRetryError, 'Could not obtain lock, will retry'
    end
  end
end
