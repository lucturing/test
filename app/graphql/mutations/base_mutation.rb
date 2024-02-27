module Mutations
  class BaseMutation < GraphQL::Schema::RelayClassicMutation
    def current_app_version
      @context[:app_version]
    end

    def current_user
      context[:current_user]
    end

    def current_admin
      context[:current_admin]
    end

    def cookies
      context ? context[:cookies] : []
    end

    def request_ip
      context ? context[:request_ip] : nil
    end

    def request_user_agent
      context ? context[:user_agent] : nil
    end

    def model_errors(instance)
      instance.errors.map { |err| error_response(err.attribute, err.message) }
    end

    def error_response(attribute, message)
      # This is the GraphQL argument which corresponds to the validation error:
      path = ['attributes', attribute.to_s.camelize(:lower)]
      { path: path, message: message }
    end

    def admin_log_params
      context ? context[:log_params] : {}
    end

    def log_event(name:, data: {}, target: 'system', source: 'graphql')
      AnalyticsEvent.create(
        name: name,
        data: data,
        ip_address: request_ip,
        target: target,
        source: source,
        user: current_user
      )
    end

    def waitlist_enabled
      ENV.fetch('GLOBAL_WAITLIST_ON', false) == 'true'
    end

    def valid_name?(name)
      return false unless name.present?
      !name.match(/[^A-Za-z\s\&,'-]/).present?
    end

    def convert_quotes(str)
      str.gsub('’', "'")
    end

    def valid_idempotency?(key)
      begin
        i =
          IdempotencyKey.create(
            key: key,
            location: self.class.name,
            user_id: current_user&.id
          )
        return i.persisted?
      rescue ActiveRecord::RecordNotUnique
        return false
      end
    end
  end
end
