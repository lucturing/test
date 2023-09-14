class Types::CommentType < Types::BaseObject
  field :id, ID, null: true
  field :body, String, null: true
  field :comment_type, String, null: true
  field :comment_read_receipts, [Types::CommentReadReceiptType], null: true
  field :conversation, Types::ConversationType, null: true
  field :created_at, GraphQL::Types::ISO8601DateTime, null: true
  field :creator_type, String, null: true
  field :creator, Types::UserType, null: true
  field :creator_avatar_url, String, null: true

  field :link_target, String, null: true
  field :source_id, ID, null: true
  field :source_type, String, null: true
  field :stripped_body, String, null: true
  field :format, String, null: true
  field :asset, Types::AssetType, null: true
  def asset
    if @object.asset
      @object.asset
    else
      OpenStruct.new(
        url: @object&.asset_url,
        type: @object&.asset_type,
        id: SecureRandom.hex,
        note: nil,
        cdn_url: nil
      )
    end
  end
  field :user_rating,
        Integer,
        null: true,
        description: 'How the user rated this comment'
  field :user_rated_at,
        GraphQL::Types::ISO8601DateTime,
        null: true,
        description: 'When the user rated this comment'
end
