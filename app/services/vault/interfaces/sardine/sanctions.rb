module Vault
  module Interfaces
    module Sardine
      class Sanctions < Base
        RESOURCE = '/v1/screening/alerts'

        def get(from:, to: Time.current)
          data = get_page(from: from, to: to)&.data
          return [] unless data
          results = data.results
          cursor = data.nextCursor

          while cursor.to_s.present?
            data = get_page(from: from, to: to, cursor: cursor)&.data
            results = data.results
            cursor = data.nextCursor
          end
          results
        end

        def get_page(from:, to: Time.current, cursor: nil)
          client.post(
            resource: RESOURCE,
            data: {
              start: in_milliseconds(from),
              end: in_milliseconds(to),
              cursor: cursor
            }
          )
        end
      end
    end
  end
end
