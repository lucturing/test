module Vault
  module Interfaces
    module Alloy
      class Journey < Base
        RESOURCE = '/v1/journeys'
        MODELS = {
          ::Alloy::Utils::ZETA_JOURNEY_V1 => {
            token: ENV['ZETA_JOURNEY_V1_TOKEN']
          },
          ::Alloy::Utils::COMPANION_MINOR_MODEL => {
            token: ENV['ZETA_COMPANION_MINOR_V1_TOKEN']
          },
          ::Alloy::Utils::COMPANION_ADULT_MODEL => {
            token: ENV['ZETA_COMPANION_ADULT_V1_TOKEN']
          }
        }

        def get(id:, model: ::Alloy::Utils::ZETA_JOURNEY_V1)
          client.get(
            resource: "#{RESOURCE}/#{MODELS[model][:token]}/applications/#{id}",
            username: ENV['ZETA_ALLOY_TOKEN'],
            password: ENV['ZETA_ALLOY_SECRET']
          )
        end

        def create(data:, model: ::Alloy::Utils::ZETA_JOURNEY_V1, proxy: true)
          client.post(
            resource: "#{RESOURCE}/#{MODELS[model][:token]}/applications",
            username: ENV['ZETA_ALLOY_TOKEN'],
            password: ENV['ZETA_ALLOY_SECRET'],
            data: data,
            proxy: proxy
          )
        end
      end
    end
  end
end
