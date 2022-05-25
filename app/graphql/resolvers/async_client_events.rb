module Resolvers
  class AsyncClientEvents < BaseResolver
    type [Types::AsyncClientEventType], null: true

    def resolve
      return AsyncClientEvent.none unless current_user
      AsyncClientEvent.where(user_id: current_user.id, processed_at: nil)
    end
  end
end
