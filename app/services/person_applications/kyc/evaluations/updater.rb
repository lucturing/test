module PersonApplications
  module Kyc
    module Evaluations
      class Updater
        attr_reader :person_application, :outcome

        def initialize(person_application:, outcome:)
          @person_application = person_application
          @outcome = outcome
        end

        def process
          unless person_application.kyc_model == Alloy::Utils::ZETA_MODEL &&
                   outcome
            return true
          end

          person_application.update(
            kyc_status: Alloy::Utils.mapped_status(outcome)
          )
          person_application
            .account_applications
            .manual_review
            .map do |aa|
              AccountApplications::Tp::Waterfall.new(account_application: aa)
                .process
            end
        end
      end
    end
  end
end
