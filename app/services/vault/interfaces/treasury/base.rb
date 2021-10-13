module Vault
  module Interfaces
    module Treasury
      class Base
        PAGE_SIZE = 100

        attr_reader :client

        def initialize(client:)
          @client = client
        end

        # to date is non-inclusive. if you provide 12/31 it only includes <= 12/30
        def paginated_get(
          from:,
          to: nil,
          resource:,
          page_size: 100,
          includes_params: false
        )
          url =
            "#{resource}#{includes_params ? '&' : '?'}page_size=#{PAGE_SIZE}&from_date=#{
              from.strftime('%Y-%m-%d')
            }"
          url += "&to_date=#{to.strftime('%Y-%m-%d')}" if to

          objects = []
          response = client.get(resource: url)

          if response.data&.data && response.data.data != []
            (objects << response.data.data).flatten!
          end

          while response.data&.page_next.present?
            url = response.data.page_next.split('treasuryprime.com')[1]
            response = client.get(resource: url)

            if response.data&.data && response.data.data != []
              (objects << response.data.data).flatten!
            end
          end

          objects
        end
      end
    end
  end
end
