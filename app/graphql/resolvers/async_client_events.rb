module Resolvers
  class AsyncClientEvents < BaseResolver
    argument :target,
             String,
             required: false,
             description: 'The target type to filter by'

    type [Types::AsyncClientEventType], null: true

    def resolve(target: 'firebase')
      return AsyncClientEvent.none unless current_user

      events =
        AsyncClientEvent.where(user_id: current_user.id, processed_at: nil)

      target ? events.where(target: target) : events
    end
  end
end
