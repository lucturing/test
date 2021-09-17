module Subscriptions
  class OverviewComingUp < BaseSubscription
    argument :limit, Integer, required: false
    argument :account_id, ID, required: false

    type Types::OverviewComingUpType

    def subscribe(limit: nil, account_id: nil)
      Resolvers::OverviewComingUp
        .new(object: nil, field: nil, context: { current_user: current_user })
        .resolve(limit: limit, account_id: account_id)
    end

    def update(limit: nil, account_id: nil)
      Resolvers::OverviewComingUp
        .new(object: nil, field: nil, context: { current_user: current_user })
        .resolve(limit: limit, account_id: account_id)
    end
  end
end
