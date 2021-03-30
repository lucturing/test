module Subscriptions
  class OverviewComingUp < BaseSubscription
    argument :limit, Integer, required: false

    type Types::OverviewComingUpType

    def subscribe(limit: nil)
      Resolvers::OverviewComingUp.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(limit: limit)
    end

    def update(limit: nil)
      Resolvers::OverviewComingUp.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(limit: limit)
    end
  end
end
