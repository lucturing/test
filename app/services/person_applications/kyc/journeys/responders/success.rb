module PersonApplications
  module Kyc
    module Journeys
      module Responders
        class Success
          attr_reader :person_application, :response

          def initialize(person_application:, response:)
            @person_application = person_application
            @response = response
          end

          def data
            @data ||= response&.data || OpenStruct.new
          end

          def process
            if data&.journey_application_token &&
               !data&._embedded&.dig('entity_applications').present?
              refetch_journey
            end

            kyc_datum.update(params)

            ::Kyc::Processor.new(kyc_datum).process
          end

          def entity_application
            # @entity_application ||=
            # data&._embedded&.dig('entity_applications')&.first
            {}
          end

          def refetch_journey
            ErrorLog.create(
              location: "#{self.class}#process",
              source: person_application,
              message: 'Alloy response has no summary',
              data: {
                outcome: data
              }
            )
            @response =
              person_application
              .vault_client
              .alloy_journey_api
              .get(id: person_application.kyc_journey_token)
              .data
          end

          def kyc_datum
            @kd ||=
              KycDatum.find_or_initialize_by(
                object_id: person_application.external_id
              )
          end

          def outcome
            Alloy::Utils::MANUAL_REVIEW

            # if entity_application['entity_application_outcome']
            #   return entity_application['entity_application_outcome']
            # end

            # if entity_application['entity_application_status'] ==
            #      'waiting_review'
            #   return Alloy::Utils::MANUAL_REVIEW
            # end
          end

          def params
            @params ||=
              {
                external_id: data.evaluation_token,
                outcome:,
                outcome_reasons:
                  (entity_application.dig('output', 'outcome_reasons') || [])
              .map { |r| r['name'] },
                alloy_full: Alloy::Utils.deep_redact(data),
                alloy: {
                  status: 'ok',
                  entity_token: entity_application['entity_token']
                },
                object_id: person_application.external_id,
                person_application:
              }
          end
        end
      end
    end
  end
end
