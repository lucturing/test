module Resolvers
  class BaseResolver < GraphQL::Schema::Resolver
    def current_app_version
      @context[:app_version]
    end

    def current_user
      @context[:current_user]
    end

    def current_admin
      @context[:current_admin]
    end

    def error_response(attribute, message)
      # This is the GraphQL argument which corresponds to the validation error:
      path = ['attributes', attribute.to_s.camelize(:lower)]
      { path: path, message: message }
    end

    def admin_log_params
      context ? context[:log_params] : {}
    end

    def waitlist_enabled
      ENV.fetch('GLOBAL_WAITLIST_ON', false) == 'true'
    end
  end
end
