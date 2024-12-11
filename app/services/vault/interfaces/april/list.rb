module Vault
  module Interfaces
    module April
      class List < Base
        RESOURCE = '/v2/outgoing/list'

        def get(user:)
          client.get(user:, resource: "#{RESOURCE}")
        end
      end
    end
  end
end
