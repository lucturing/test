module Astra
  module Authorizable
    extend ActiveSupport::Concern

    included do
      def ensure_authorization
        if user.astra_access_token.blank?
          @errors << { message: 'User has not authorized' }
          return false
        end

        if user.astra_access_token_expires_at.present? &&
             Time.current.before?(user.astra_access_token_expires_at)
          return true
        end
        if user.astra_refresh_token_expires_at &&
             user.astra_refresh_token_expires_at.before?(Time.current)
          @errors << { message: 'User refresh token has expired' }
          return false
        end

        if user.astra_access_token_expires_at &&
             user.astra_access_token_expires_at.before?(Time.current)
          authorizer.authorize
          @errors = []
          user.reload
        end

        if user.astra_access_token_expires_at &&
             user.astra_access_token_expires_at.before?(Time.current)
          @errors << { message: 'User access token has expired' }
          return false
        end

        return false if @errors.present?
      end

      def authorizer
        @authorizer ||= Authorizer.new(user: user)
      end
    end
  end
end
