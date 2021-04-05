module Subscriptions
  class Accounts < BaseSubscription
    argument :force_refresh, Boolean, required: false
    type [Types::AccountType]

    def subscribe(force_refresh: false)
      Resolvers::Accounts.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(force_refresh: force_refresh)
    end

    def update(force_refresh: false)
      Resolvers::Accounts.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(force_refresh: force_refresh)
    end
  end
end
