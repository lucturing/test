module PersonApplications
  class OfacEnrollmentJob < ActiveJob::Base
    queue_as :low

    def perform(person_application_id:)
      person_application =
        ::PersonApplication.find_by(id: person_application_id)
      Kyc::ZetaAlloy::OfacEnroller.new(person_application: person_application)
        .process
    end
  end
end
