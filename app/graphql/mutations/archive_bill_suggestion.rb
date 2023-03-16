module Mutations
  class ArchiveBillSuggestion < BaseMutation
    description 'Soft deletes a recurring item stream object for bill suggestions'

    field :errors, [Types::ErrorType], null: true
    field :ok, Boolean, null: true

    argument :id, ID, required: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            conversation: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      unless user_convo
        return(
          OpenStruct.new(
            conversation: nil,
            errors: [error_response('id', 'does not exist')]
          )
        )
      end

      if user_convo.update(deleted_at: Time.now.utc)
        OpenStruct.new(
          conversation: current_user.conversations.find_by(id: id),
          errors: []
        )
      else
        OpenStruct.new(errors: model_errors(user_convo), conversation: nil)
      end
    end
  end
end
