module Astra
  module Authorizable
    extend ActiveSupport::Concern

    included do
      def ensure_authorization
        if user.astra_access_token.blank?
          ErrorLog.create(
            location: "#{self.class.name}#ensure_authorization",
            message: 'User has not authorized with Astra',
            source: user,
            data: { user_id: user.id }
          )
          @errors << { message: 'User has not authorized with Astra' }
          return false
        end
        return true unless access_token_expired?

        authorizer.authorize
        if authorizer.errors.any?
          @errors += authorizer.errors
          return false
        end

        user.reload

        return unless access_token_expired?

        ErrorLog.create(
          location: "#{self.class.name}#ensure_authorization",
          message: 'User access token could not be refreshed.',
          source: user,
          data: { 
            user_id: user.id,
            errors: authorizer.errors
          }
        )
        @errors << { message: 'User access token could not be refreshed.' }
        false
      end

      def access_token_expired?
        user.astra_access_token_expires_at? &&
          user.astra_access_token_expires_at.before?(Time.current)
      end

      def authorizer
        @authorizer ||= Authorizer.new(user:)
      end
    end
  end
end
