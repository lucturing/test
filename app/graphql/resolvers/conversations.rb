module Resolvers
  class Conversations < BaseResolver
    argument :include_deleted, Boolean, required: false

    type [Types::ConversationType], null: true

    def resolve(include_deleted: false)
      return ::Conversation.none unless current_user

      if include_deleted
        current_user.conversations
      else
        ::Conversation.where(id: current_user.user_conversations.not_deleted.pluck(:conversation_id))
      end
    end
  end
end