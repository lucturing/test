module Vault
  module Interfaces
    module Treasury
      class CardEvent < Base
        RESOURCE = '/card_event'

        def get(card_id:, from:, to: nil)
          resource = "#{RESOURCE}?card_id=#{card_id}"
          paginated_get(
            from: from,
            to: to,
            resource: resource,
            includes_params: true
          )
        end

        def find(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end
      end
    end
  end
end
