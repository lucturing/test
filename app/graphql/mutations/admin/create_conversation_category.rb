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
          conversation.conversation_categories.find_by(name: name)

        if existing_category.present?
          return(
            OpenStruct.new(
              ok: false,
              errors: [
                error_response(
                  'category',
                  'already assigned to this conversation'
                )
              ]
            )
          )
        end

        conversation.conversation_categories <<
          ConversationCategory.find_by(name: name)

        if conversation
             .reload
             .conversation_categories
             .pluck(:name)
             .include?(name)
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(
            ok: false,
            errors: [
              error_response(
                'category',
                'could not be assigned to the conversation'
              )
            ]
          )
        end
      end
    end
  end
end
