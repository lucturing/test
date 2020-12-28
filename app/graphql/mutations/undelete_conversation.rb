module Mutations
  class UndeleteConversation < BaseMutation
    description 'Undeletes a conversation for a user'

    field :errors, [Types::ErrorType], null: true
    field :conversation, Types::ConversationType, null: true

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

      user_convo = current_user.user_conversations.find_by(conversation_id: id)

      unless user_convo
        return(
          OpenStruct.new(
            conversation: nil, errors: [error_response('id', 'does not exist')]
          )
        )
      end

      if user_convo.update(deleted_at: nil)
        OpenStruct.new(
          conversation: current_user.conversations.find_by(id: id), errors: []
        )
      else
        OpenStruct.new(errors: model_errors(user_convo), conversation: nil)
      end
    end
  end
end
