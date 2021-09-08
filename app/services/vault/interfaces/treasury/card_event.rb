module Vault
  module Interfaces
    module Treasury
      class CardEvent < Base
        RESOURCE = '/card_event'

        def get(account_id:, from:, to: nil)
          resource = "#{RESOURCE}?id=#{account_id}"
          paginated_get(from: from, to: to, resource: resource)
        end
      end
    end
  end
end
