module PersonApplications
  module Kyc
    module Journeys
      class Updater
        attr_reader :person_application, :response

        def initialize(person_application:)
          @person_application = person_application
        end

        def process
          return false unless person_application.kyc_journey_token.present?

          updated_kyc =
            Responders::Success.new(
              person_application:,
              response:
            ).params

          if updated_kyc[:outcome].nil?
            # happens during alloy error statuses - nothing to see here.
            return nil
          end

          person_application.update(
            kyc_status: Alloy::Utils.mapped_status(updated_kyc[:outcome])
          )

          if person_application.kyc_status.in?(
            [
              PersonApplication::APPROVED_STATUS,
              PersonApplication::DENIED_STATUS
            ]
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

        def response
          @response =
            person_application.vault_client.alloy_journey_api.get(
              id: person_application.kyc_journey_token,
              model: person_application.kyc_model
            )
        end
      end
    end
  end
end
