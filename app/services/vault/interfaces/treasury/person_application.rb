module Vault
  module Interfaces
    module Treasury
      class PersonApplication < Base
        RESOURCE = '/apply/person_application'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def create(params:, idempotency_key: nil)
          client.post(
            resource: RESOURCE,
            data: params,
            idempotency_key: idempotency_key,
            proxy: client.context == Vault::Client::TP_FBO_KEY
          )
        end
      end
    end
  end
end
