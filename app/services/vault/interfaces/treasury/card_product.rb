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

        def update(id:, params:)
          client.patch(resource: "#{RESOURCE}/#{id}", data: params)
        end
      end
    end
  end
end
