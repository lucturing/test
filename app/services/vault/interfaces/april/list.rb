module Vault
  module Interfaces
    module April
      class List < Base
        RESOURCE = '/v1/outgoing/list'

        def get(email:)
          client.get(user_id: email, resource: "#{RESOURCE}")
        end
      end
    end
  end
end
