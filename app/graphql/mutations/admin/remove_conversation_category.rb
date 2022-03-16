module Mutations
  module Admin
    class RemoveConversationCategory < BaseMutation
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

        conversation = Conversation.find_by(id: conversation_id)
        unless conversation.present?
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('conversation', 'could not be found')]
            )
          )
        end

        ccc =
          conversation.conversation_category_conversations.find_by(
            conversation_category_id: category_id
          )

        unless ccc.present?
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('category', 'could not be found')]
            )
          )
        end

        if ccc.destroy
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(
            ok: false,
            errors: [error_response('category', 'could not be deleted')]
          )
        end
      end
    end
  end
end
