module Vault
  module Interfaces
    module Treasury
      class IncomingAch < Base
        RESOURCE = '/incoming_ach'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def all(from:, to: nil, account_id: nil)
          resource = "#{RESOURCE}"
          resource += '?account_id=' + account_id if account_id

          paginated_get(from: from, to: to, resource: resource)
        end
      end
    end
  end
end
