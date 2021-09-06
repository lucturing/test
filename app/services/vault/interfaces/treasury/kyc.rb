module Vault
  module Interfaces
    module Treasury
      class Kyc < Base
        RESOURCE = '/apply/kyc'
        PAGE_SIZE = 100

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def all(from:, to: nil)
          resource = "#{RESOURCE}"

          url =
            "#{resource}?page_size=#{PAGE_SIZE}&from_date=#{
              from.strftime('%Y-%m-%d')
            }"
          url += "&to_date=#{to.strftime('%Y-%m-%d')}" if to

          response = client.get(resource: url)

          kyc = []

          if response.data&.data && response.data.data != []
            (kyc << response.data.data).flatten!
          end

          while response.data&.page_next.present?
            url = response.data.page_next.split('treasuryprime.com')[1]
            response = client.get(resource: url)

            if response.data&.data && response.data.data != []
              (kyc << response.data.data).flatten!
            end
          end

          kyc
        end
      end
    end
  end
end
