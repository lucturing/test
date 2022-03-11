module Mutations
  module Admin
    class CreateConversationCategory < BaseMutation
      description 'Creates a category for a specified conversation'

      argument :conversation_id, ID, required: true
      argument :name, Types::Enum::ConversationCategoryType, required: true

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

        convo = Conversation.find_by(id: conversation_id)
        unless convo
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('conversation', 'could not be found')]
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

        cc = ConversationCategory.create(name: name, conversation_id: convo.id)
        if cc.persisted?
          OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(
            ok: false,
            errors: [error_response('category', 'could not be created ')]
          )
        end
      end
    end
  end
end
