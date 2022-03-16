module Mutations
  module Admin
    class DeleteConversationCategory < BaseMutation
      description 'Deletes a conversation category'

      argument :conversation_id, ID, required: true
      argument :category_id, ID, required: true

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(conversation_id:, category_id:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        convo = Conversation.find_by(id: conversation_id)
        unless convo
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('conversation', 'could not be found')]
            )
          )
        end

        category_to_delete =
          convo.conversation_categories.find_by(id: category_id)

        unless category_to_delete.present?
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('category', 'could not be found')]
            )
          )
        end

        if category_to_delete.destroy
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(
            ok: false,
            errors: [error_response('category', 'could not be deleted ')]
          )
        end
      end
    end
  end
end
