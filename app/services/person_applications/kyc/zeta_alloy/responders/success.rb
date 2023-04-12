module PersonApplications
  module Kyc
    module ZetaAlloy
      module Responders
        class Success < Base
          def process
            if data&.evaluation_token && !data&.summary&.dig('outcome')
              ErrorLog.create(
                location: "#{self.class}#process",
                source: person_application,
                message: 'Alloy response has no summary',
                data: {
                  evaluation_id: data.evaluation_token,
                  outcome: data
                }
              )
              @response =
                pa
                  .vault_client
                  .alloy_evaluation_api
                  .get_evaluation(id: pa.evaluation_id)
                  .data
            end

            kyc_datum.update(params)

            unless kyc_datum.persisted?
              ErrorLog.create(
                location: "#{self.class}#process",
                source: person_application,
                message: 'Zeta Alloy KYC Storage Error',
                data: {
                  errors: kyc_datum.errors.full_messages,
                  evaluation_id: data.evaluation_token,
                  outcome: kyc_datum.outcome
                }
              )
              return false
            end

            to_update = { evaluation_id: data.evaluation_token }
            status = Alloy::Utils.mapped_status(kyc_datum.outcome)
            to_update[:kyc_status] = status
            to_update[:initial_kyc_status] = status unless person_application
              .initial_kyc_status

            if person_application.update(to_update)
              ::Kyc::ProcessorJob.perform_later(id: kyc_datum.id)
            end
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
