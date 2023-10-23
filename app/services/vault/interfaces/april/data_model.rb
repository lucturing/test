module Vault
  module Interfaces
    module April
      class DataModel < Base
        RESOURCE = '/v2/outgoing/invoke'

        def post(user:, data_model_id:, data: {})
          client.post(
            user: user,
            resource: "#{RESOURCE}/#{data_model_id}",
            data: data
          )
        end
      end
    end
  end
end
