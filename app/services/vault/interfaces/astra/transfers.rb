module Vault
  module Interfaces
    module Astra
      class Transfers < Base
        RESOURCE = '/v1/transfers'

        def all(access_token:, account_id: nil, status: nil, cursor_id: nil)
          data = {}

          # Account ID restricts to only transfers made FROM this account
          # if provided. If not provided, all transfers are returned.
          data[:source_id] = account_id if account_id.present?
          data[:status] = status if status.present?
          data[:cursor_id] = cursor_id if cursor_id.present?
          data[:paginate] = true if cursor_id.present?

          client.get(
            resource: "#{RESOURCE}?#{data.to_query}",
            user_header_token: access_token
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
