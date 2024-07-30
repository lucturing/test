module Astra
  module Identity
    class Tokenizer
      include Astra::Vaultable
      REFRESH_EXPIRY_DAYS = 10
      GENERIC_ERROR_COPY =
        'An error occurred related to loading the Instant Transfers service. Please try again later.'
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
          AnalyticsEvent.create(
            name: 'Astra user token retrieval failed',
            data: {
              response: token_response.data
            },
            user:
          )
          return false
        end

        data = user_authorization_response.data

        if user_authorization_response.success?
          user.update(
            astra_access_token: data.access_token,
            astra_refresh_token: data.refresh_token,
            astra_access_token_expires_at:
              Time.current + data.expires_in.seconds,
            astra_refresh_token_expires_at:
              Time.current + REFRESH_EXPIRY_DAYS.days
          )
        else
          AnalyticsEvent.create(
            name: 'Astra user authorization failed',
            data: {
              response: user_authorization_response.data,
              params: token_params
            },
            user:
          )
          suspended = user_authorization_response&.data&.description&.include?('suspended')

          ErrorLog.create(
            message: 'Failed authorize Astra token for user',
            source: user,
            location: "#{self.class}#process",
            escalation: suspended ? ErrorLog::CX_ESCALATION : 'none',
            data: {
              response: user_authorization_response.data,
              params: token_params
            }
          )
          message =
            if suspended
              'We were not able to authorize your information for Instant Transfers. If you believe this is an error, please contact your Concierge.'
            else
              GENERIC_ERROR_COPY
            end

          @errors << { message: }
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
          vault_client.astra_identity_api.authorize(params: { token: })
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
