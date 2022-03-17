module Mutations
  module Admin
    class CreateConversationCategory < BaseMutation
      description 'Creates a category for a specified conversation'

      argument :conversation_id, ID, required: true
      argument :name, Types::Enum::ConversationCategoryNameType, required: true

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(conversation_id:, name:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        unless ConversationCategory::LIST.include?(name)
          return(
            OpenStruct.new(
              ok: false,
              errors: [
                error_response('name', 'is not part of approved names list')
              ]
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

        existing_category =
          conversation.conversation_categories.where(name: name).first

        if existing_category.present?
          return(
            OpenStruct.new(
              ok: false,
              errors: [
                error_response(
                  'category',
                  'already exists for this conversation'
                )
              ]
            )
          )
        end

        ccc =
          ConversationCategoryConversation.create(
            conversation_id: conversation_id,
            conversation_category_id:
              ConversationCategory.find_by(name: name).id
          )

        if ccc.persisted?
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(
            ok: false,
            errors: [
              error_response('category', 'could not be added to conversation ')
            ]
          )
        end
      end
    end
  end
end
