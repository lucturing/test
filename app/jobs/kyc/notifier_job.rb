module Kyc
  class NotifierJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      account_application = ::AccountApplication.find_by(id: id)
      if account_application.blank?
        raise SafeJobRetryError,
              "Account Application with id ##{id} not yet found"
      end

      if account_application
        begin
          Kyc::ManualReview::Notifier.new(
            account_application: account_application
          ).process
        rescue RedisMutex::LockError
          raise SafeJobRetryError, 'Could not optain lock, will retry'
        end
      end
    end
  end
end
