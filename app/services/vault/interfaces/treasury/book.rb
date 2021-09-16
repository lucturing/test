module Vault
  module Interfaces
    module Treasury
      class Book < Base
        RESOURCE = '/book'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def where(from:, to: nil)
          paginated_get(from: from, to: to, resource: RESOURCE)
        end

        def all
          client.get(resource: RESOURCE)
        end

        def create(params:, idempotency_key:)
          client.post(
            resource: RESOURCE,
            data: params,
            idempotency_key: idempotency_key
          )
        end

        def cancel(id:)
          client.patch(
            resource: "#{RESOURCE}/#{id}",
            data: {
              status: Transfer::CANCELED_STATUS
            }
          )
        end
      end
    end
  end
end
