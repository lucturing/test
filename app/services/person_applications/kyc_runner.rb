module PersonApplications
  class KycRunner
    attr_reader :person_application

    def initialize(person_application:)
      @person_application = person_application
    end

    def process
      if person_application.kyc_evaluation_token ||
           person_application.kyc_journey_token
        return person_application
      end

      if person_application.kyc_model == Alloy::Utils::ZETA_JOURNEY_V1
        Kyc::Journeys::Creator.new(person_application: person_application)
          .process
      else
        Kyc::Evaluations::Creator.new(person_application: person_application)
          .process
      end

      # return the updated person application
      @person_application = person_application.reload
    end
  end
end
