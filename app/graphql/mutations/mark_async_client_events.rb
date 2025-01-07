module Mutations
  class MarkAsyncClientEvents < BaseMutation
    description 'Edits async client event objects'

    argument :ids, [ID], required: true, description: 'An array of Ids to edit'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(ids:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      AsyncClientEvent
        .where(user_id: current_user.id, id: ids, processed_at: nil)
        .update_all(processed_at: Time.current,
                    updated_at: Time.current)

      OpenStruct.new(ok: true, errors: [])
    end
  end
end
