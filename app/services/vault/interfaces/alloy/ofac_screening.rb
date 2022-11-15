module Vault
  module Interfaces
    module Alloy
      class OfacScreening < Base
        RESOURCE = '/v1/evaluations'

        def enroll(person_application_id:)
          params = OpenStruct.new(params)
          client.post(
            resource: RESOURCE,
            username: ENV.fetch('OFAC_WORKFLOW_TOKEN'),
            password: ENV.fetch('OFAC_WORKFLOW_SECRET'),
            headers: {
              'alloy-external-entity-id' => person_application_id
            }
          )
        end
      end
    end
  end
end
