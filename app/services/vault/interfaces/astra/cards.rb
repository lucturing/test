module Vault
  module Interfaces
    module Astra
      class Cards < Base
        RESOURCE = '/v1/cards'

        def all(access_token:)
          client.get(resource: RESOURCE, user_header_token: access_token)
        end

        def get(id:, access_token:)
          client.get(
            resource: "#{RESOURCE}/#{id}",
            user_header_token: access_token
          )
        end

        def create(access_token:, data: {})
          client.post(
            resource: RESOURCE,
            user_header_token: access_token,
            data: data,
            secure: true,
            proxy: true
          )
        end
      end
    end
  end
end
