module Vault
  module Interfaces
    module Astra
      class Identity < Base
        RESOURCE = '/v1/partner/identity'

        def get_token(params:)
          client.post(resource: "#{RESOURCE}/verification", data: params)
        end
      end
    end
  end
end
