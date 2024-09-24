module Astra
  module Identity
    class Tokenizer
      include Astra::Vaultable
      REFRESH_EXPIRY_DAYS = 10
      GENERIC_ERROR_COPY =
        'An error occurred related to loading ' \
        'the Instant Transfers service. Please try again later.'.freeze
      attr_reader :user, :errors

      def initialize(user:)
        @user = user
        @errors = []
      end

      def process
        return unless validate && errors.blank?

        user_authorization_response.success? ? handle_success : handle_error
      end

      def handle_success
        user.update(
          astra_access_token: data.access_token,
          astra_refresh_token: data.refresh_token,
          astra_access_token_expires_at:
            Time.current + data.expires_in.seconds,
          astra_refresh_token_expires_at:
            Time.current + REFRESH_EXPIRY_DAYS.days
        )
      end

      def handle_error
        AnalyticsEvent.create(
          name: 'Astra user authorization failed',
          data: {
            response: user_authorization_response.data,
            params: token_params
          },
          user:
        )

        ErrorLog.create(
          message: 'Failed authorize Astra token for user',
          source: user,
          location: "#{self.class}#process",
          escalation: if suspended?
                        ErrorLog::CX_ESCALATION
                      else
                        ErrorLog::DEFAULT_ESCALATION
                      end,
          data: {
            response: data,
            params: token_params
          }
        )
        message =
          if suspended?
            'We were not able to authorize your information for Instant ' \
            'Transfers. If you believe this is an error, please contact ' \
            'your Concierge.'
          else
            GENERIC_ERROR_COPY
          end
        if suspended?
          user.accounts.map do |account|
            [Bank::ASTRA_DEPOSIT_FEATURE, Bank::ASTRA_FEATURE].map do |feature|
              Accounts::FeatureGate::Updater.new(
                account:,
                feature:
              ).bank_feature.disable!(admin: Admin.system_account)
            end
          end
        end

        @errors << { message: }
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

      def validate
        unless user.astra_intent_approved?
          @errors << {
            message:
              'User intent has not been approved. Tokenization cannot yet occur.'
          }
          return false
        end

        return true unless token.blank?

        @errors << { message: GENERIC_ERROR_COPY }
        AnalyticsEvent.create(
          name: 'Astra user token retrieval failed',
          data: {
            response: token_response.data
          },
          user:
        )
        false
      end

      def suspended?
        data&.description&.include?('suspended') || false
      end

      def data
        user_authorization_response&.data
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
