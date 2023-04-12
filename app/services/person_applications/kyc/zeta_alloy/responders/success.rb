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
            status = Alloy::Utils.mapped_status(kyc_datum.outcome)

            to_update = { evaluation_id: data.evaluation_token }
            to_update[:kyc_status] = status
            to_update[:initial_kyc_status] = status unless person_application
              .initial_kyc_status
            to_update[:kyced_at] = Time.current unless person_application
              .kyced_at

            person_application.update(to_update)
            if person_application.status == Alloy::Utils::DENIED
              person_application.user.update(
                kyc_application_denied_at: Time.current
              )
            elsif person_application.status == Alloy::Utils::MANUAL_REVIEW
              handle_manual_review
            end

            kyc_datum.update(processed_at: Time.current)
          end

          def refetch_evaluation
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

          def handle_manual_review
            person_application.update(awaiting_documentation: true)
            Kyc::NotifierJob
              .set(wait_until: 2.minutes.from_now)
              .perform_later(
                account_application_id:
                  person_application
                    .account_applications
                    .where(status: Treasury::Utils::MANUAL_REVIEW)
                    .last
                    .id
              )
          end
        end
      end
    end
  end
end
