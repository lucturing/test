class Types::AdminCommentType < Types::BaseObject
  field :asset, Types::AdminAssetType, null: true
  def asset
    OpenStruct.new(
      url: @object&.asset_url(width: 2000, height: 2000),
      type: @object&.asset_type
    )
  end
  field :asset_deleter, Types::AdminType, null: true, method: :asset_deleted_by
  field :asset_deleted_at, GraphQL::Types::ISO8601DateTime, null: true
  field :id, ID, null: true
  field :body, String, null: true
  field :conversation, Types::ConversationType, null: true
  field :comment_type, String, null: true
  field :comment_read_receipts, [Types::CommentReadReceiptType], null: true
  field :creator, Types::Union::CommentCreatorType, null: true
  field :creator_type, String, null: true
  field :creator_id, ID, null: true

  field :created_at, GraphQL::Types::ISO8601DateTime, null: true
  field :cx_rating,
        Integer,
        null: true,
        description: 'How CX rated this comment'
  field :sam_rating,
        String,
        null: true,
        description: 'How CX rated this comment'
  field :cx_feedback_text,
        String,
        null: true,
        description: 'Feedback from CX on this comment'

  field :source_id, ID, null: true
  field :source_type, String, null: true

  field :updated_at, GraphQL::Types::ISO8601DateTime, null: true

  field :user_rating,
        Integer,
        null: true,
        description: 'How the user rated this comment'

  field :user_rated_at,
        GraphQL::Types::ISO8601DateTime,
        null: true,
        description: 'When the user rated this comment'
end
