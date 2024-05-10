module Astra
  module Identity
    class Tokenizer
      include Astra::Vaultable
      REFRESH_EXPIRY_DAYS = 10
      GENERIC_ERROR_COPY =
        'An error occurred related to loading debit card transfers. Please try again later.'
      attr_reader :user, :errors

      def initialize(user:)
        @user = user
        @errors = []
      end

      def process
        unless user.astra_intent_approved?
          @errors << {
            message:
              'User intent has not been approved. Tokenization cannot yet occur.'
          }
          return false
        end

        if token.blank?
          @errors << { message: GENERIC_ERROR_COPY }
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
          ErrorLog.create(
            message: 'Failed authorize Astra token for user',
            source: user,
            location: "#{self.class}#process",
            data: {
              response: user_authorization_response.data
            }
          )
          @errors << { message: GENERIC_ERROR_COPY }
        end
      end

      def token
        @token ||=
          token_response
            .data
            &.token
            .tap do |token|
              if token.blank?
                ErrorLog.create(
                  message: 'Failed to get Astra token for user',
                  source: user,
                  location: "#{self.class}#token",
                  data: token_response.data
                )
              end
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
