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

        category_to_remove = ConversationCategory.find_by(id: category_id)

        unless category_to_remove.present?
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('category', 'could not be found')]
            )
          )
        end

        if category_to_remove.conversation_id == conversation_id
          category_to_remove.update(conversation_id: nil)
          return OpenStruct.new(ok: true, errors: [])
        else
          return(
            OpenStruct.new(
              ok: false,
              errors: [
                error_response(
                  'category',
                  'is not associated with conversation_id '
                )
              ]
            )
          )
        end
      end
    end
  end
end
