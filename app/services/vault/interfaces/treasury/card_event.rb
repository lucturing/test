module Vault
  module Interfaces
    module Treasury
      class CardEvent < Base
        RESOURCE = '/card_event'

        def get(card_id:, from:, to: nil)
          paginated_get(
            from: from,
            to: to,
            resource: RESOURCE,
            params: {
              card_id: card_id
            }
          )
        end

        def find(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end
      end
    end
  end
end
