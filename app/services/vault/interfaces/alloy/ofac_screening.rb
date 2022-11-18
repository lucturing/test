module Vault
  module Interfaces
    module Alloy
      class OfacScreening < Base
        RESOURCE = '/v1/evaluations'

        def enroll(person_application_id:)
          client.post(
            resource: RESOURCE,
            username: ENV.fetch('OFAC_WORKFLOW_TOKEN'),
            password: ENV.fetch('OFAC_WORKFLOW_SECRET'),
            headers: {
              'alloy-external-entity-id' => person_application_id.to_s
            }
          )
        end
      end
    end
  end
end
