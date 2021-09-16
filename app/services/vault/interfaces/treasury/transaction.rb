module Vault
  module Interfaces
    module Treasury
      class Transaction < Base
        RESOURCE = '/account'
        RESOURCE_SUFFIX = 'transaction'

        def get(account_id:, from:, to: nil)
          resource = "#{RESOURCE}/#{account_id}/#{RESOURCE_SUFFIX}"

          paginated_get(from: from, to: to, resource: resource)
        end
      end
    end
  end
end
