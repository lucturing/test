module Types
  class SubscriptionType < GraphQL::Schema::Object
    field :conversations,
          subscription: Subscriptions::Conversations,
          subscription_scope: :current_user_id

    field :conversation,
          Types::ConversationType,
          'A conversation',
          null: true do
      argument :conversation_id, ID, required: true
    end

    def conversation(conversation_id:)
      Conversation.find(conversation_id)
    end
  end
end
