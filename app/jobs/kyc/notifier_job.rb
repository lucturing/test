module Kyc
  class NotifierJob < ActiveJob::Base
    queue_as :low

    def perform(account_application_id:, kyc_datum_id:)
      account_application =
        ::AccountApplication.find_by(id: account_application_id)
      if account_application.blank?
        raise SafeJobRetryError,
              "Account Application with id ##{account_application_id} not yet found"
      end

      if account_application
        begin
          Kyc::ManualReview::Notifier.new(
            account_application: account_application,
            kyc_datum_id: kyc_datum_id
          ).process
        rescue RedisMutex::LockError
          raise SafeJobRetryError, 'Could not optain lock, will retry'
        end
      end
    end
  end
end
