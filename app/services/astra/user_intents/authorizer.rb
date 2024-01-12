module Astra
  module UserIntents
    class Authorizer < Base
      REFRESH_EXPIRY_DAYS = 10

      attr_reader :user, :code, :errors

      delegate :astra_access_token,
               :astra_refresh_token,
               :astra_access_token_expires_at,
               :astra_refresh_token_expires_at,
               to: :user

      def initialize(user:, code: nil)
        @user = user
        @code = code
        @errors = []
      end

      def authorization_url
        "#{ENV.fetch('ASTRA_OAUTH_URL')}?client_id=#{vault_client.astra_adapter.client_id}&redirect_uri=#{URI.encode_www_form_component(ENV.fetch('ASTRA_REDIRECT_URI'))}&response_type=code&user_intent_id=#{user.astra_user_intent_id}&phone=#{user.phone_number}&phone_read_only=true"
      end

      # Used to initial authorize a user via the OAuth flow with a code
      def authorize
        if user.astra_user_intent_id.blank?
          @errors << { message: 'User intent does not exist' }
          return nil
        end

        unless code.present?
          @errors << { message: 'A null code cannot be authorized' }
          return nil
        end

        if authorize_response&.success?
          update_from_response(authorize_response)
        else
          if authorize_response.data.text
            @errors << { message: authorize_response.data.text }
          end
          return false
        end
      end

      # Used to regenerate an access and refresh token while the refresh token is still valid.
      def refresh_authorization
        if astra_refresh_token_expires_at &&
             astra_refresh_token_expires_at.before?(Time.current)
          @errors << {
            astra_refresh_token:
              'The refresh token has expired. User will need to re-authorize.'
          }
          return false
        end

        if refresh_response&.success?
          update_from_response(refresh_response)
        else
          if refresh_response.data.text
            @errors << { message: refresh_response.data.text }
          end
          return false
        end
      end

      def update_from_response(response)
        user.update(
          astra_access_token: response.data.access_token,
          astra_refresh_token: response.data.refresh_token,
          astra_access_token_expires_at:
            Time.current + response.data.expires_in.seconds,
          astra_refresh_token_expires_at:
            Time.current + REFRESH_EXPIRY_DAYS.days
        )
      end

      def authorize_response
        @response ||=
          vault_client.astra_authorize_api.authorize(
            code: code,
            redirect_uri: ENV.fetch('ASTRA_REDIRECT_URI')
          )
      end

      def refresh_response
        @response ||=
          vault_client.astra_authorize_api.refresh(
            refresh_token: astra_refresh_token,
            redirect_uri: ENV.fetch('ASTRA_REDIRECT_URI')
          )
      end
    end
  end
end
