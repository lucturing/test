module Vault
  module Interfaces
    module Treasury
      class Transaction < Base
        RESOURCE = '/account'
        RESOURCE_SUFFIX = 'transaction'

        def get(id:)
          client.get(resource: "#{RESOURCE_SUFFIX}/#{id}")
        end

        def all(account_id:, from:, to: nil)
          resource = "#{RESOURCE}/#{account_id}/#{RESOURCE_SUFFIX}"

          paginated_get(from: from, to: to, resource: resource)
        end

        def update(id:, data:)
          client.patch(resource: "#{RESOURCE_SUFFIX}/#{id}", data: data)
        end
      end
    end
  end
end
