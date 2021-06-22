module Vault
  module Interfaces
    module Treasury
      class Card < Base
        RESOURCE = '/person'
        RESOURCE_SUFFIX = 'card'

        def get(id:, owner_id:)
          client.get(
            resource: "#{RESOURCE}/#{owner_id}/#{RESOURCE_SUFFIX}/#{id}"
          )
        end

        def get_marqeta_token(id:)
          client.get(resource: "#{RESOURCE_SUFFIX}/#{id}/token")
        end

        def all_for_owner(owner_id:)
          client.get(resource: "#{RESOURCE}/#{owner_id}/#{RESOURCE_SUFFIX}")
        end

        def create(owner_id:, account_id:, idempotency_key:, card_type: 'debit')
          client.post(
            resource: "#{RESOURCE}/#{owner_id}/#{RESOURCE_SUFFIX}",
            data: { account_id: account_id, type: card_type },
            idempotency_key: idempotency_key
          )
        end

        def update(id:, params:)
          client.patch(resource: "#{RESOURCE_SUFFIX}/#{id}", data: params)
        end
      end
    end
  end
end
