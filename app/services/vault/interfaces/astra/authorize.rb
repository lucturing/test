module Vault
  module Interfaces
    module Astra
      class Authorize < Base
        # If you're trying to authorize a user, you
        # probably want the Identity class (this one
        # is for a web-based oauth flow)
        RESOURCE = '/v1/oauth/token'

        def authorize(code:, redirect_uri:)
          client.post(
            resource: RESOURCE,
            content_type: 'application/x-www-form-urlencoded',
            data: {
              grant_type: 'authorization_code',
              code: code,
              redirect_uri: redirect_uri
            }
          )
        end

        def refresh(refresh_token:, redirect_uri:)
          client.post(
            resource: RESOURCE,
            content_type: 'application/x-www-form-urlencoded',
            data: {
              grant_type: 'refresh_token',
              refresh_token: refresh_token,
              redirect_uri: redirect_uri
            }
          )
        end
      end
    end
  end
end
