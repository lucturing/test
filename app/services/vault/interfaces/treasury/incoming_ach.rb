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

          paginated_get(
            from: from,
            to: to,
            resource: resource,
            params: {
              account_id: account_id
            }
          )
        end
      end
    end
  end
end
