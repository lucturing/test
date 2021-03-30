module Subscriptions
  class OverviewComingUp < BaseSubscription
    argument :limit, Integer, required: false

    type Types::OverviewComingUpType

    def subscribe(limit: Resolvers::OverviewComingUp::DEFAULT_LIMIT)
      Resolvers::OverviewComingUp.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(limit: limit)
    end

    def update(limit: Resolvers::OverviewComingUp::DEFAULT_LIMIT)
      Resolvers::OverviewComingUp.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(limit: limit)
    end
  end
end
