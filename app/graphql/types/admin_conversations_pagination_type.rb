module Types
  class AdminConversationsPaginationType < BaseObject
    description 'The conversations and page count'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :conversations, [Types::AdminConversationType], null: true
    field :total_conversations, Integer, null: true
    field :page_count, Integer, null: true
    field :unread_conversations, Integer, null: true
    field :in_progress_conversations, Integer, null: true
    field :waiting_on_cx, Integer, null: true
  end
end
