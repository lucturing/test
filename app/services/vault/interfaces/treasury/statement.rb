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
      end
    end
  end
end
