module Vault
  module Interfaces
    module Treasury
      class Card < Base
        RESOURCE = '/person'
        RESOURCE_SUFFIX = 'card'
        FBO_RESOURCE = '/card'

        def get(id:, owner_id: nil, include_card_data: false)
          resource =
            if client.fbo?
              "#{FBO_RESOURCE}/#{id}"
            else
              "#{RESOURCE}/#{owner_id}/#{RESOURCE_SUFFIX}/#{id}"
            end
          data = include_card_data ? { show_pan: true, show_cvv: true } : nil
          client.get(resource: resource, data: data)
        end

        def get_marqeta_token(id:)
          client.get(resource: "#{FBO_RESOURCE}/#{id}/token")
        end

        def all_for_account(account_id:)
          client.get(resource: "#{FBO_RESOURCE}?account_id=#{account_id}")
        end

        def all_for_owner(owner_id:)
          client.get(resource: "#{RESOURCE}/#{owner_id}/#{RESOURCE_SUFFIX}")
        end

        def create(params:, idempotency_key:)
          resource =
            if client.fbo?
              "#{FBO_RESOURCE}"
            else
              "#{RESOURCE}/#{params[:person_id]}/#{RESOURCE_SUFFIX}"
            end
          client.post(
            resource: resource,
            data: client.fbo? ? params : params.except(:person_id),
            idempotency_key: idempotency_key
          )
        end

        def update(id:, params:)
          client.patch(resource: "#{FBO_RESOURCE}/#{id}", data: params)
        end
      end
    end
  end
end
