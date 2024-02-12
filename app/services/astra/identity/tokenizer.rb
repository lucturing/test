module Astra
  module Identity
    class Tokenizer
      include Astra::Vaultable
      REFRESH_EXPIRY_DAYS = 10

      attr_reader :user, :errors

      def initialize(user:)
        @user = user
        @errors = errors
      end

      def process
        if token.blank?
          @errors << { message: 'Failed to get token' }
          return false
        end

        if user_authorization_response.success?
          data = user_authorization_response.data
          user.update(
            astra_access_token: data.access_token,
            astra_refresh_token: data.refresh_token,
            astra_access_token_expires_at:
              Time.current + data.expires_in.seconds,
            astra_refresh_token_expires_at:
              Time.current + REFRESH_EXPIRY_DAYS.days
          )
        else
          @errors << { message: user_authorization_response.data.error }
        end
      end

      def token
        @token ||=
          token_response
            .data
            &.token
            .tap do |token|
              @errors << { message: token_response.data.error } if token.blank?
            end
      end

      def user_authorization_response
        @user_authorization_response ||=
          vault_client.astra_identity_api.authorize(params: { token: token })
      end

      def token_response
        @token_response ||=
          vault_client.astra_identity_api.get_token(params: token_params)
      end

      def token_params
        base = {
          provider: 'zeta',
          provider_data: {
            customer_id: "zeta_#{user.id}"
          }
        }

        if user.astra_id
          base[:user_id] = user.astra_id
        elsif user.astra_user_intent_id
          base[:user_intent_id] = user.astra_user_intent_id
        end
        base
      end
    end
  end
end
