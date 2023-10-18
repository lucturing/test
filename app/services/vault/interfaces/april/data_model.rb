module Vault
  module Interfaces
    module April
      class DataModel < Base
        RESOURCE = '/v2/outgoing/invoke'

        def post(email:, data_model_id:)
          client.post(user_id: email, resource: "#{RESOURCE}/#{data_model_id}")
        end
      end
    end
  end
end
