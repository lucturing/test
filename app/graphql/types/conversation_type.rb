class Types::ConversationType < Types::BaseObject
  field :id, ID, null: true
  field :chat_enabled, Boolean, null: true
  field :source_type, String, null: true
  field :source_id, ID, null: true
  field :users, [Types::UserType], null: true
  field :comments, [Types::CommentType], null: true
end
