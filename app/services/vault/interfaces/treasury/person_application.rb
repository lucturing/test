module Vault
  module Interfaces
    module Treasury
      class PersonApplication < Base
        RESOURCE = '/apply/person_application'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def create(params:, idempotency_key: nil, proxy: false)
          client.post(
            resource: RESOURCE,
            data: params,
            idempotency_key: idempotency_key,
            proxy: proxy
          )
        end
      end
    end
  end
end
