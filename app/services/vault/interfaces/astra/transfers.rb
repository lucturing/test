module Vault
  module Interfaces
    module Astra
      class Transfers < Base
        RESOURCE = '/v1/transfers'

        def all(access_token:, account_id:, status: nil, cursor_id: nil)
          data = { source_id: account_id }
          data[:status] = status if status.present?
          data[:cursor_id] = cursor_id if cursor_id.present?
          data[:paginate] = true if cursor_id.present?

          client.get(
            resource: RESOURCE,
            user_header_token: access_token,
            data: data
          )
        end

        def get(id:, access_token:)
          client.get(
            resource: "#{RESOURCE}/#{id}",
            user_header_token: access_token
          )
        end

        def cancel(id:, access_token:)
          client.post(
            resource: "#{RESOURCE}/#{id}/cancel",
            user_header_token: access_token
          )
        end
      end
    end
  end
end
