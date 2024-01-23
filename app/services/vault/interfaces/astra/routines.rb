module Vault
  module Interfaces
    module Astra
      class Routines < Base
        RESOURCE = '/v1/routines'

        def all(access_token:, cursor_id: nil)
          url =
            cursor_id.present? ? "#{RESOURCE}?cursor_id=#{cursor_id}" : RESOURCE
          client.get(resource: url, user_header_token: access_token)
        end

        def get(id:, access_token:)
          client.get(
            resource: "#{RESOURCE}/#{id}",
            user_header_token: access_token
          )
        end

        def create_account_to_card(access_token:, data:, idempotency_key: nil)
          client.post(
            resource: "#{RESOURCE}/account-to-card",
            user_header_token: access_token,
            data: data
          )
        end

        def destroy(id:, access_token:)
          client.delete(
            resource: "#{RESOURCE}/#{id}",
            user_header_token: access_token
          )
        end
      end
    end
  end
end
