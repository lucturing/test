module Vault
  module Interfaces
    module Treasury
      class CardProduct < Base
        RESOURCE = '/cardproduct'

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end

        def all
          client.get(resource: "#{RESOURCE}")
        end
      end
    end
  end
end
