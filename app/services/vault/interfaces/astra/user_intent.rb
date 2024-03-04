module Vault
  module Interfaces
    module Astra
      class UserIntent < Base
        RESOURCE = '/v1/user_intent'

        def create(params:, proxy: false)
          client.post(resource: RESOURCE, data: params, proxy: proxy)
        end

        def get(id:)
          client.get(resource: "#{RESOURCE}/#{id}")
        end
      end
    end
  end
end
