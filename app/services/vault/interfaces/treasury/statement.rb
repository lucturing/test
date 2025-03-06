module Vault
  module Interfaces
    module Treasury
      class Statement < Base
        RESOURCE = '/account'
        RESOURCE_SUFFIX = 'statement'

        def get(id:, date:)
          d = date.strftime('%Y-%m')
          client.get(resource: "#{RESOURCE}/#{id}/#{RESOURCE_SUFFIX}?date=#{d}")
        end

        def generate(account_id:, data:)
          client.post(resource: "/account/#{account_id}/statement",
                      data:)
        end

        def get(account_id:, id:)
          client.get(
            resource: "/account/#{account_id}/tax_document/#{id}"
          )
        end
      end
    end
  end
end
