module Subscriptions
  class BaseSubscription < GraphQL::Schema::Subscription
    object_class Types::BaseObject
    field_class GraphQL::Schema::Field
    argument_class GraphQL::Schema::Argument

    def current_user
      @context[:current_user]
    end
  end
end