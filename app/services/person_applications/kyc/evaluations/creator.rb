module PersonApplications
  module Kyc
    module Evaluations
      class Creator
        attr_reader :person_application

        alias app person_application
        delegate :user, to: :app

        def initialize(person_application:)
          @person_application = person_application
        end

        def process
          if response.data['evaluation_token'].present?
            app.update(
              kyced_at: Time.current,
              kyc_evaluation_token: response.data['evaluation_token'],
              kyc_entity_token: response.data['entity_token']
            )

            Responders::Success.new(person_application: app, response: response)
              .process
          else
            Responders::Error.new(person_application: app, response: response)
              .process
          end
        end

        def response
          @response ||= client.create_evaluation(data: params, proxy: true)
        end

        def client
          @client ||= Vault::Client.new.alloy_evaluation_api
        end

        def params
          Models::EntityProfile.new(person_application: person_application).to_h
        end
      end
    end
  end
end
