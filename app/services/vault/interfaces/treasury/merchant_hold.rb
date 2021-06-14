module Vault
  module Interfaces
    module Treasury
      class MerchantHold < Base
        RESOURCE = '/account'
        RESOURCE_SUFFIX = 'active_holds'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}/#{RESOURCE_SUFFIX}")
        end
      end
    end
  end
end
