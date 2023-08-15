module Vault
  module Interfaces
    module Treasury
      class ApplyAdditional < Base
        RESOURCE = '/apply/additional_person_application'

        def get(id:)
          client.get(resource: RESOURCE + "/#{id}")
        end

        def create(params:, idempotency_key:)
          client.post(
            resource: RESOURCE,
            idempotency_key: idempotency_key,
            data: params
          )
        end
      end
    end
  end
end
