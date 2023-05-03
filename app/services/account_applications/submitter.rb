module AccountApplications
  class Submitter
    attr_reader :account_application

    def initialize(account_application:)
      @account_application = account_application
    end

    def process(async: true)
      if account_application.kyc_model == Alloy::Utils::ZETA_MODEL
        if async
          if ENV['SERVER_ENV'] == 'preprod' &&
               account_application
                 .users
                 .map(&:last_name)
                 .map(&:downcase)
                 .include?('delayed')
            AccountApplications::SubmitterJob
              .set(wait_until: 10.minutes.from_now)
              .perform_later(id: account_application.id)
          else
            AccountApplications::SubmitterJob.perform_later(
              id: account_application.id
            )
          end
        else
          account_application.submit
        end
      else
        account_application.submit
      end
    end
  end
end
