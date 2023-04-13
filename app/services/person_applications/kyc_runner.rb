module PersonApplications
  class KycRunner
    attr_reader :person_application

    alias app person_application

    def initialize(person_application:)
      @person_application = person_application
    end

    def process
      return person_application unless app.kyc_model == Alloy::Utils::ZETA_MODEL
      return person_application if app.kyc_evaluation_token

      Kyc::ZetaAlloy::Creator.new(person_application: app).process

      # return the updated person application
      @person_application = person_application.reload
    end
  end
end
