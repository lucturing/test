module Types
  class SubscriptionType < GraphQL::Schema::Object
    field :conversations,
          subscription: Subscriptions::Conversations,
          subscription_scope: :current_user_id

    field :overview_coming_up,
          subscription: Subscriptions::OverviewComingUp,
          subscription_scope: :current_user_id

    field :accounts,
          subscription: Subscriptions::Accounts,
          subscription_scope: :current_user_id

    field :account,
          subscription: Subscriptions::Account,
          subscription_scope: :current_user_id

    field :funding_options,
          subscription: Subscriptions::FundingOptions,
          subscription_scope: :current_user_id

    field :team_feature_adoption_level,
          subscription: Subscriptions::TeamFeatureAdoptionLevel,
          subscription_scope: :current_user_id
  end
end
