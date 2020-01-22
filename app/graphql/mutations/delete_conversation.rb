module Mutations
  class DeleteConversation < BaseMutation
    description 'Soft deletes a conversation for a user'

    field :errors, [Types::ErrorType], null: true
    field :conversation, Types::ConversationType, null: true

    argument :id, ID, required: true

    def resolve(id:)
      return OpenStruct.new(
        conversation: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      user_convo = current_user.user_conversations.find_by(conversation_id: id)

      return OpenStruct.new(
        conversation: nil,
        errors: [error_response('id', 'does not exist')]
      ) unless user_convo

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
