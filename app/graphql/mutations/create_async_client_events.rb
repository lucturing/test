module Mutations
  class CreateAsyncClientEvents < BaseMutation
    description 'Edits async client event objects'

    argument :obj_id,
             ID,
             required: false,
             description: 'The ID of the object being targeted'
    argument :obj_type,
             String,
             required: false,
             description: 'The class name of the object being targeted'
    argument :user_ids,
             [ID],
             required: true,
             description: 'An array of User IDs to present this to'
    argument :target,
             String,
             required: false,
             description: 'The target of this event, e.g. firebase or user'
    argument :name,
             String,
             required: true,
             description: 'The codename of the event'

    field :async_client_events, [Types::AsyncClientEventType], null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(user_ids:, obj_id: nil, obj_type: nil, name:, target: 'user')
      unless current_user
        return(
          OpenStruct.new(
            async_client_events: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      events =
        user_ids.map do |id|
          user = current_user.partners.find_by(id: id)
          return nil unless user
          AsyncClientEvents::Creator.new(
            user: user,
            obj_id: obj_id,
            obj_type: obj_type,
            name: name,
            target: target
          ).process
        end

      OpenStruct.new(async_client_events: events, errors: [])
    end
  end
end
