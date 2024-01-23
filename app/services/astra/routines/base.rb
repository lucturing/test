module Astra
  module Routines
    class Base
      attr_reader :user, :errors

      def vault_client
        @vault_client ||= Vault::Client.new
      end

      def validate_authorization
        if user.astra_access_token.blank?
          @errors << { message: 'User has not authorized' }
          return
        end

        if user.astra_access_token_expires_at &&
             user.astra_access_token_expires_at.before?(Time.current)
          @errors << { message: 'User access token has expired' }
          return
        end
      end

      def ensure_authorization
        if user.astra_access_token_expires_at.present? &&
             Time.current.before?(user.astra_access_token_expires_at)
          return true
        end
        if user.astra_refresh_token_expires_at &&
             user.astra_refresh_token_expires_at.before?(Time.current)
          @errors << { message: 'User refresh token has expired' }
          return false
        end

        validate_authorization

        authorizer.refresh_authorization
        @errors = []
        user.reload

        validate_authorization

        return false if @errors.present?
      end

      def authorizer
        @authorizer ||= UserIntents::Authorizer.new(user: user)
      end
    end
  end
end
