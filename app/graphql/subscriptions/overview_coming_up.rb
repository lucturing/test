module Subscriptions
  class OverviewComingUp < BaseSubscription
    argument :limit, Integer, required: false

    type Types::OverviewComingUpType, null: true

    def subscribe(limit: 4)
      Resolvers::OverviewComingUp.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(limit: limit)
    end

    def update(limit: 4)
      Resolvers::OverviewComingUp.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(limit: limit)
    end
  end
end
