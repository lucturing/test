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
        def paginated_get(from:, to: nil, resource:, page_size: 100, params: {})
          pagination_params = {
            page_size: PAGE_SIZE,
            from_date: from.strftime('%Y-%m-%d')
          }
          pagination_params[:to_date] = to.strftime('%Y-%m-%d') if to
          pagination_params.merge!(params)

          objects = []
          response =
            client.get(resource: "#{resource}?#{pagination_params.to_query}")

          if response.data&.data && response.data.data != []
            (objects << response.data.data).flatten!
          end

          total = 0
          while response.data&.page_next.present? && total < 10
            q = response.data.page_next.split('?')[1]
            new_params = URI.decode_www_form(q).to_h
            pagination_params.merge!(new_params) if new_params.keys.present?

            response =
              client.get(resource: "#{resource}?#{pagination_params.to_query}")

            if response.data&.data && response.data.data != []
              (objects << response.data.data).flatten!
            end
            total += 1
          end

          objects
        end
      end
    end
  end
end
