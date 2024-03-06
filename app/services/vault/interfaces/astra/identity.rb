module Vault
  module Interfaces
    module Astra
      class Identity < Base
        RESOURCE = '/v1/partner/identity'

        def get_token(params:)
          client.post(resource: "#{RESOURCE}/verification", data: params)
        end

        def authorize(params:)
          # Example:
          # POST /v1/partner/identity/token
          # {
          #   "token": "token_123456",
          #   "user_consent_captured": true,
          #   "expires_in": 300
          # }
          # Response
          # {
          #   "access_token": "access_token_abc123",
          #   "expires_in": 7200,
          #   "refresh_token": "refresh_token_abc123",
          #   "token_type": “Bearer”
          # }
          client.post(
            resource: "#{RESOURCE}/token",
            data: {
              token: params[:token],
              user_consent_captured: true,
              expires_in: params[:expires_in] || 7200
            }
          )
        end
      end
    end
  end
end
