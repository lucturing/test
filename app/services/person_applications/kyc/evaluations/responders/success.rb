module PersonApplications
  module Kyc
    module Evaluations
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

# Response Example:
# {
#   journey_application_token: 'JA-vupWlEYOgqwok8H2A4OY',
#   external_partner_id: nil,
#   external_group_id: nil,
#   status: 'completed',
#   sandbox: true,
#   created_at: 1_693_409_958_727,
#   updated_at: 1_693_409_959_335,
#   closed_at: 1_693_409_959_335,
#   recent_outcome: nil,
#   complete_outcome: 'Approved',
#   journey_application_status: 'Approved',
#   is_archived: false,
#   is_escalated: false,
#   is_shadow_application: false,
#   is_part_of_shadow_test: false,
#   is_rerun: false,
#   archived_at: nil,
#   terminal_reconciliation_output: {},
#   _embedded: {
#     'rerun' => {},
#     'child_entities' => [
#       {
#         'external_entity_identifier' => nil,
#         'name' => 'Kevin Hopkins',
#         'token' => 'P-v0FH8plivbdNacyhVZe9',
#         'type' => 'person',
#         'entity_application_token' => 'EA-fSh6MMrp4zVfgxRaXmmZ',
#         'entity_application_status' => 'completed',
#         'entity_application_outcome' => 'approved',
#         'entity_application_branch_name' => 'persons',
#         'created' => '2023-08-30T15:39:18.749Z',
#         'sandbox_persona_name' => nil
#       }
#     ],
#     'entity_applications' => [
#       {
#         'entity_token' => 'P-v0FH8plivbdNacyhVZe9',
#         'entity_application_token' => 'EA-fSh6MMrp4zVfgxRaXmmZ',
#         'entity_application_outcome' => 'approved',
#         'entity_application_status' => 'completed',
#         'entity_application_status_details' => nil,
#         'external_entity_identifier' => nil,
#         'output' => {
#           'outcome_reasons' => [],
#           'tags' => [
#             'LN Name Match',
#             'LN SSN Match',
#             'LN DOB Match',
#             'LN/Ekata Address Match',
#             'Phone Match'
#           ],
#           'output_attributes' => {},
#           'matrix_models' => {}
#         }
#       }
#     ],
#     'entity' => {
#       'external_entity_identifier' => nil,
#       'name' => nil,
#       'token' => 'G-Vvt8zKnm5huITbi1YXgH',
#       'type' => 'group'
#     },
#     'events' => [
#       {
#         'journey_application_event_token' => '25848415',
#         'journey_application_token' => 'JA-vupWlEYOgqwok8H2A4OY',
#         'type' => 'started_application',
#         'timestamp' => 1_693_409_958_736,
#         'entity_token' => nil,
#         'entity_application_token' => nil,
#         '_embedded' => {
#           'node' => {
#             'id' => nil,
#             'name' => nil,
#             'type' => nil
#           }
#         },
#         '_links' => {}
#       },
#       {
#         'journey_application_event_token' => '25848416',
#         'journey_application_token' => 'JA-vupWlEYOgqwok8H2A4OY',
#         'type' => 'started_evaluation',
#         'timestamp' => 1_693_409_958_787,
#         'evaluation_token' => 'S-EtxPgSPTzTGVAinfEDsU',
#         'entity_token' => 'P-v0FH8plivbdNacyhVZe9',
#         'entity_application_token' => 'EA-fSh6MMrp4zVfgxRaXmmZ',
#         '_embedded' => {
#           'node' => {
#             'id' => '85d40020-cc27-4f01-ac70-52ad29d50c53',
#             'name' => nil,
#             'type' => 'workflow',
#             'config' => {
#               'application_token' => 'PdRMr4783q2lyWnEz5VFcl237cl3jCQs',
#               'workflow_token' => 'PdRMr4783q2lyWnEz5VFcl237cl3jCQs',
#               'application_version_id' => 32,
#               'workflow_version_id' => 32,
#               'workflow_type' => 'person',
#               'workflow_current_version' => nil
#             },
#             'workflow_name' => 'Zeta Individual Onboarding'
#           }
#         },
#         '_links' => {
#           'evaluation' => {
#             'href' => '/v1/evaluations/S-EtxPgSPTzTGVAinfEDsU'
#           }
#         },
#         'evaluation_tokens_sorted_by_created_dec' => ['S-EtxPgSPTzTGVAinfEDsU']
#       },
#       {
#         'journey_application_event_token' => '25848417',
#         'journey_application_token' => 'JA-vupWlEYOgqwok8H2A4OY',
#         'type' => 'completed_evaluation',
#         'timestamp' => 1_693_409_959_186,
#         'outcome' => 'Approved',
#         'evaluation_token' => 'S-EtxPgSPTzTGVAinfEDsU',
#         'entity_token' => 'P-v0FH8plivbdNacyhVZe9',
#         'entity_application_token' => 'EA-fSh6MMrp4zVfgxRaXmmZ',
#         '_embedded' => {
#           'node' => {
#             'id' => '85d40020-cc27-4f01-ac70-52ad29d50c53',
#             'name' => nil,
#             'type' => 'workflow',
#             'config' => {
#               'application_token' => 'PdRMr4783q2lyWnEz5VFcl237cl3jCQs',
#               'workflow_token' => 'PdRMr4783q2lyWnEz5VFcl237cl3jCQs',
#               'application_version_id' => 32,
#               'workflow_version_id' => 32,
#               'workflow_type' => 'person',
#               'workflow_current_version' => nil
#             },
#             'workflow_name' => 'Zeta Individual Onboarding'
#           }
#         },
#         '_links' => {
#           'evaluation' => {
#             'href' => '/v1/evaluations/S-EtxPgSPTzTGVAinfEDsU'
#           }
#         },
#         'evaluation_tokens_sorted_by_created_dec' => ['S-EtxPgSPTzTGVAinfEDsU']
#       },
#       {
#         'journey_application_event_token' => '25848418',
#         'journey_application_token' => 'JA-vupWlEYOgqwok8H2A4OY',
#         'type' => 'completed_branch',
#         'timestamp' => 1_693_409_959_239,
#         'outcome' => 'Approved',
#         'entity_token' => 'P-v0FH8plivbdNacyhVZe9',
#         'entity_application_token' => 'EA-fSh6MMrp4zVfgxRaXmmZ',
#         '_embedded' => {
#           'node' => {
#             'id' => 'd5cc92ba-1f71-428a-9e2d-22fcebd1fa82',
#             'name' => nil,
#             'type' => 'outcome',
#             'config' => {
#               'outcome' => 'Approved'
#             }
#           }
#         },
#         '_links' => {}
#       },
#       {
#         'journey_application_event_token' => '25848419',
#         'journey_application_token' => 'JA-vupWlEYOgqwok8H2A4OY',
#         'type' => 'started_reconciliation',
#         'timestamp' => 1_693_409_959_273,
#         'entity_token' => nil,
#         'entity_application_token' => nil,
#         '_embedded' => {
#           'node' => {
#             'id' => nil,
#             'name' => nil,
#             'type' => nil
#           }
#         },
#         '_links' => {}
#       },
#       {
#         'journey_application_event_token' => '25848420',
#         'journey_application_token' => 'JA-vupWlEYOgqwok8H2A4OY',
#         'type' => 'completed_reconciliation',
#         'timestamp' => 1_693_409_959_317,
#         'outcome' => 'Approved',
#         'entity_token' => nil,
#         'entity_application_token' => nil,
#         '_embedded' => {
#           'node' => {
#             'id' => nil,
#             'name' => nil,
#             'type' => nil
#           }
#         },
#         '_links' => {}
#       },
#       {
#         'journey_application_event_token' => '25848421',
#         'journey_application_token' => 'JA-vupWlEYOgqwok8H2A4OY',
#         'type' => 'completed_application',
#         'timestamp' => 1_693_409_959_326,
#         'outcome' => 'Approved',
#         'entity_token' => nil,
#         'entity_application_token' => nil,
#         '_embedded' => {
#           'node' => {
#             'id' => nil,
#             'name' => nil,
#             'type' => nil
#           }
#         },
#         '_links' => {}
#       }
#     ],
#     'journey' => {
#       'journey_name' => 'Zeta Journey',
#       'journey_type' => 'application',
#       'journey_token' => 'J-apPJeujEgTs97622x4aC',
#       'journey_version_num' => '2',
#       '_links' => {
#         'self' => {
#           'href' => '/v1/journeys/J-apPJeujEgTs97622x4aC'
#         },
#         'callback_by_entity_application_token' => {}
#       }
#     }
#   },
#   _links: {
#     'self' => {
#       'href' =>
#         '/v1/journeys/J-apPJeujEgTs97622x4aC/applications/JA-vupWlEYOgqwok8H2A4OY'
#     }
#   }
# }
