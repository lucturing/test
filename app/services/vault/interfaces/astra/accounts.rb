module Vault
  module Interfaces
    module Astra
      class Accounts < Base
        RESOURCE = '/v1/accounts'

        def all(access_token:)
          client.get(resource: RESOURCE, user_header_token: access_token)
        end

        def get(id:, access_token:)
          client.get(
            resource: "#{RESOURCE}/#{id}",
            user_header_token: access_token
          )
        end

        def create(
          access_token:,
          account_number:,
          routing_number:,
          bank_account_type:,
          name:,
          institution_id:
        )
          client.post(
            resource: "#{RESOURCE}/create",
            secure: true,
            user_header_token: access_token,
            data: {
              account_number: account_number,
              routing_number: routing_number,
              bank_account_type: bank_account_type,
              name: name,
              institution_id: institution_id
            }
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
