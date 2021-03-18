module Subscriptions
  class Conversations < BaseSubscription
    argument :include_deleted, Boolean, required: false
    type [Types::ConversationType]

    def subscribe(include_deleted: false)
      return Conversation.none unless current_user

      if include_deleted
        current_user.conversations
      else
        current_user.conversations.joins(:user_conversations).where(
          user_conversations: { deleted_at: nil }
        )
      end
    end
  end
end
