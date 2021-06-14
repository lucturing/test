module Vault
  module Interfaces
    module Treasury
      class Ach < Base
        RESOURCE = '/ach'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def create(params:, idempotency_key:)
          client.post(
            resource: RESOURCE, data: params, idempotency_key: idempotency_key
          )
        end

        def cancel(id:)
          client.patch(
            resource: "#{RESOURCE}/#{id}",
            data: { status: Transfer::CANCELED_STATUS }
          )
        end
      end
    end
  end
end
