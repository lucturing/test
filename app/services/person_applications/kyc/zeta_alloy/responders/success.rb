module PersonApplications
  module Kyc
    module ZetaAlloy
      module Responders
        class Success < Base
          def process
            if data&.evaluation_token && !data&.summary&.dig('outcome')
              refetch_evaluation
            end

            kyc_datum.update(params)
            person_application.update(
              kyc_evaluation_token: data.evaluation_token
            )
            ::Kyc::Processor.new(kyc_datum).process
          end

          def refetch_evaluation
            ErrorLog.create(
              location: "#{self.class}#process",
              source: person_application,
              message: 'Alloy response has no summary',
              data: {
                kyc_evaluation_token: data.evaluation_token,
                kyc_entity_token: data.entity_token,
                outcome: data
              }
            )
            @response =
              person_application
                .vault_client
                .alloy_evaluation_api
                .get_evaluation(id: person_application.kyc_evaluation_token)
                .data
          end

          def kyc_datum
            @kd ||=
              KycDatum.find_or_initialize_by(
                object_id: person_application.external_id
              )
          end

          def params
            @params ||=
              {
                external_id: data.evaluation_token,
                outcome: data.summary['outcome'],
                outcome_reasons: data.summary['outcome_reasons'],
                alloy_full: Alloy::Utils.deep_redact(data),
                alloy: {
                  status: 'ok',
                  entity_token: data.evaluation_token
                },
                object_id: person_application.external_id,
                person_application: person_application
              }
          end
        end
      end
    end
  end
end
