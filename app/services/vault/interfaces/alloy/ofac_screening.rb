module Vault
  module Interfaces
    module Alloy
      class OfacScreening < Base
        RESOURCE = '/v1/evaluations'

        def enroll(data:)
          entity_token = person_application.alloy_entity_token
          if entity_token.blank?
            raise ArgumentError,
                  "Cannot enroll PersonApplication #{person_application.id} without an Alloy entity token"
          end

          client.post(
            resource: RESOURCE,
            username: ENV.fetch('OFAC_WORKFLOW_TOKEN'),
            password: ENV.fetch('OFAC_WORKFLOW_SECRET'),
            headers: {
              'alloy-entity-token' => entity_token.to_s
            },
            data: data
          )
        end
      end
    end
  end
end
