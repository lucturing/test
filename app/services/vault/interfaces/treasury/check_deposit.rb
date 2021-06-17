module Vault
  module Interfaces
    module Treasury
      class CheckDeposit < Base
        RESOURCE = '/check_deposit'
        PAGE_SIZE = 100

        def get(id:)
          client.get(resource: RESOURCE + "/#{id}")
        end

        def where(from:, to: nil)
          url =
            "#{RESOURCE}?page_size=#{PAGE_SIZE}&from_date=#{
              from.strftime('%Y-%m-%d')
            }"
          url += "&to_date=#{to.strftime('%Y-%m-%d')}" if to

          response = client.get(resource: url)
          records = []

          if response.data&.data && response.data.data != []
            (records << response.data.data).flatten!
          end

          while response.data&.page_next.present?
            url = response.data.page_next.split('treasuryprime.com')[1]
            response = client.get(resource: url)
            if response.data&.data && response.data.data != []
              (records << response.data.data).flatten!
            end
          end
          records
        end

        def create(params:, idempotency_key: nil)
          client.post(
            resource: RESOURCE, data: params, idempotency_key: idempotency_key
          )
        end
      end
    end
  end
end
