module Vault
  module Interfaces
    module Alloy
      class Entity < Base
        RESOURCE = '/v1/entities/persons'

        def update(id:, data:)
          client.patch(
            resource: "#{RESOURCE}/#{id}",
            data:,
            username: ENV['ZETA_ALLOY_TOKEN'],
            password: ENV['ZETA_ALLOY_SECRET']
          )
        end
      end
    end
  end
end
