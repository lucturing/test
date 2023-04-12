module AccountApplications
  class Submitter
    attr_reader :account_application

    def initialize(account_application:)
      @account_application = account_application
    end

    def process(async: true)
      if account_application.kyc_model == Alloy::Utils::ZETA_MODEL
        if async
          AccountApplications::SubmitterJob.perform_later(
            id: account_application.id
          )
        else
          account_application.submit
        end
      else
        account_application.submit
      end
    end
  end
end
