module PersonApplications
  module Kyc
    module Journeys
      class Creator
        attr_reader :person_application

        alias app person_application
        delegate :user, to: :app

        def initialize(person_application:)
          @person_application = person_application
        end

        def process
          if response.data.journey_application_token.present?
            app.update(
              kyced_at: Time.current,
              kyc_journey_token: response.data.journey_application_token,
              kyc_journey_status: 'manual_review',
              kyc_entity_token: SecureRandom.uuid
              # response.data._embedded['child_entities'][0]['token']
            )
            person_application.update(submitted_payload: person_app_data)
            Responders::Success.new(person_application: app, response:)
                               .process
          else
            Responders::Error.new(person_application: app, response:)
                             .process
          end
        end

        def response
          @response ||= OpenStruct.new(
            data: OpenStruct.new(
              journey_application_token: SecureRandom.uuid,
              _embedded: {
                'child_entities': [{ token: SecureRandom.uuid }]
              }
            )
          )
          # @response ||=
          #   client.create(
          #     data: {
          #       entities: [{
          #         external_entity_id: person_application.external_id, data: person_app_data
          #       }]
          #     },
          #     proxy: true,
          #     model: person_application.kyc_model
          #   )
        end

        def client
          @client ||= person_application.vault_client.alloy_journey_api
        end

        def person_app_data
          if person_application.companion?
            Models::CompanionEntityProfile
          else
            Models::EntityProfile
          end.new(person_application:).to_h
        end
      end
    end
  end
end
