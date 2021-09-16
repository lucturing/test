class Types::AdminCommentType < Types::BaseObject
  field :id, ID, null: true
  field :body, String, null: true
  field :creator, Types::Union::CommentCreatorType, null: true
  field :creator_type, String, null: true
  field :creator_id, ID, null: true
  field :created_at, String, null: true
  def created_at
    @object.created_at.iso8601
  end

  field :source_id, ID, null: true
  field :source_type, String, null: true
  field :conversation, Types::ConversationType, null: true
  field :comment_read_receipts, [Types::CommentReadReceiptType], null: true

  field :asset, Types::AdminAssetType, null: true
  def asset
    OpenStruct.new(
      url: @object&.asset_url,
      type: @object&.asset_type,
      key: @object&.asset_key
    )
  end
end
