module Companions
  class Submitter
    attr_reader :companion, :account_application, :errors

    def initialize(companion:)
      @companion = companion
      @errors = []
    end

    def process
      @account_application = account_app_creator.process

      unless account_application && account_application.persisted?
        @errors = account_app_creator.errors
        return false
      end
      return true
    end

    def account_app_creator
      @account_app_creator ||=
        AccountApplications::Creators::Companion.new(
          person_application: person_application,
          account: companion.account
        )
    end

    def person_application
      @person_application ||= person_app_creator.process
    end

    def person_app_creator
      @person_app_creator ||=
        PersonApplications::Creator.new(user: companion, kyc_model: kyc_model)
    end

    def kyc_model
      if companion.date_of_birth <= 18.years.ago
        Alloy::Utils::COMPANION_ADULT_MODEL
      else
        Alloy::Utils::COMPANION_MINOR_MODEL
      end
    end
  end
end
