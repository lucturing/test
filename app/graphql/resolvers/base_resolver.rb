module Resolvers
  class BaseResolver < GraphQL::Schema::Resolver
    def current_user
      @context[:current_user]
    end

    def error_response(attribute, message)
      # This is the GraphQL argument which corresponds to the validation error:
      path = ['attributes', attribute.to_s.camelize(:lower)]
      { path: path, message: message }
    end
  end
end
