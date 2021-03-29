module Subscriptions
  class Conversations < BaseSubscription
    argument :include_deleted, Boolean, required: false
    type [Types::ConversationType]

    def subscribe(include_deleted: false)
      Resolvers::Conversations.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(include_deleted: include_deleted)
    end

    def update(include_deleted: false)
      Resolvers::Conversations.new(
        object: nil, field: nil, context: { current_user: current_user }
      ).resolve(include_deleted: include_deleted)
    end
  end
end
