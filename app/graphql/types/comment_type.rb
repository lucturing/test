class Types::CommentType < Types::BaseObject
  field :id, ID, null: true
  field :body, String, null: true
  field :creator_type, String, null: true
  field :creator, Types::UserType, null: true

  field :created_at, String, null: true
  def created_at
    @object.created_at.iso8601
  end

  field :source_id, ID, null: true
  field :source_type, String, null: true
  field :conversation, Types::ConversationType, null: true
  field :comment_read_receipts, [Types::CommentReadReceiptType], null: true
  field :link_target, String, null: true
end
