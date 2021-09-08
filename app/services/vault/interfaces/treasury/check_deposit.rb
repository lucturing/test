module Vault
  module Interfaces
    module Treasury
      class CheckDeposit < Base
        RESOURCE = '/check_deposit'

        def get(id:)
          client.get(resource: RESOURCE + "/#{id}")
        end

        def where(from:, to: nil)
          paginated_get(from: from, to: to, resource: RESOURCE)
        end

        def create(params:, idempotency_key: nil)
          client.post(
            resource: RESOURCE,
            data: params,
            idempotency_key: idempotency_key
          )
        end
      end
    end
  end
end
