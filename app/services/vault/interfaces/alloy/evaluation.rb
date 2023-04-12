module Vault
  module Interfaces
    module Alloy
      class Evaluation < Base
        RESOURCE = '/v1/evaluations'
        MODELS = {
          ::Alloy::Utils::ZETA_MODEL => {
            token: ENV['ZETA_ALLOY_TOKEN'],
            secret: ENV['ZETA_ALLOY_SECRET']
          }
        }

        def get_evaluation(id:, model: ::Alloy::Utils::ZETA_MODEL)
          client.get(
            resource: "#{RESOURCE}/#{id}",
            username: MODELS[model][:token],
            password: MODELS[model][:secret]
          )
        end

        def create_evaluation(
          data:,
          model: ::Alloy::Utils::ZETA_MODEL,
          proxy: true
        )
          client.post(
            resource: RESOURCE,
            username: MODELS[model][:token],
            password: MODELS[model][:secret],
            data: data,
            proxy: proxy
          )
        end
      end
    end
  end
end
