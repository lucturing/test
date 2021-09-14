module Resolvers
  class Conversations < BaseResolver
    argument :include_deleted, Boolean, required: false

    type [Types::ConversationType], null: true

    def resolve(include_deleted: false)
      return ::Conversation.none unless current_user

      if current_user.locked?
        return(
          current_user.conversations.where(code: ::Conversation::LOCKED_CODE)
        )
      end

      if include_deleted
        current_user
          .conversations
          .includes(:comments)
          .order('comments.created_at DESC')
      else
        ::Conversation
          .joins(:user_conversations)
          .where(
            user_conversations: {
              user_id: current_user.id,
              deleted_at: nil
            }
          )
          .includes(:comments)
          .order('comments.created_at DESC')
      end
    end
  end
end
