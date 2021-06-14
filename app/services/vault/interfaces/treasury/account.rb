module Vault
  module Interfaces
    module Treasury
      class Account < Base
        RESOURCE = '/account'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end
      end
    end
  end
end
