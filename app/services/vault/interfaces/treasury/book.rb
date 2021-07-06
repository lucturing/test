module Vault
  module Interfaces
    module Treasury
      class Book < Base
        RESOURCE = '/book'
        PAGE_SIZE = 100

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def where(from:, to: nil)
          resource = RESOURCE

          url =
            "#{resource}?page_size=#{PAGE_SIZE}&from_date=#{
              from.strftime('%Y-%m-%d')
            }"
          url += "&to_date=#{to.strftime('%Y-%m-%d')}" if to

          response = client.get(resource: url)
          books = []
          if response.data&.data && response.data.data != []
            (books << response.data.data).flatten!
          end
          while response.data&.page_next.present?
            url = response.data.page_next.split('treasuryprime.com')[1]
            response = client.get(resource: url)
            if response.data&.data && response.data.data != []
              (books << response.data.data).flatten!
            end
          end
          books
        end

        def all
          client.get(resource: RESOURCE)
        end

        def create(params:, idempotency_key:)
          client.post(
            resource: RESOURCE,
            data: params,
            idempotency_key: idempotency_key
          )
        end

        def cancel(id:)
          client.patch(
            resource: "#{RESOURCE}/#{id}",
            data: {
              status: Transfer::CANCELED_STATUS
            }
          )
        end
      end
    end
  end
end
