module Subscriptions
  class FundingOptions < BaseSubscription
    argument :account_id, ID, required: true

    type Types::FundingOptionsType

    def subscribe(account_id:)
      Resolvers::FundingOptions
        .new(object: nil, field: nil, context: { current_user: current_user })
        .resolve(account_id: account_id)
    end

    def update(account_id:)
      Resolvers::FundingOptions
        .new(object: nil, field: nil, context: { current_user: current_user })
        .resolve(account_id: account_id)
    end
  end
end
