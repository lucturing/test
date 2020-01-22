module Types
  class SubscriptionType < GraphQL::Schema::Object
    extend GraphQL::Subscriptions::SubscriptionRoot

    field :time_and_color, subscription: Subscriptions::TimeAndColor, subscription_scope: :current_user_id
  end
end