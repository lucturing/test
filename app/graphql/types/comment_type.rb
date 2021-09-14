class Types::CommentType < Types::BaseObject
  class Asset < ::Types::BaseObject
    field :url, String, null: true
    field :type, String, null: true
  end

  field :id, ID, null: true
  field :body, String, null: true
  field :comment_read_receipts, [Types::CommentReadReceiptType], null: true
  field :conversation, Types::ConversationType, null: true
  field :created_at, GraphQL::Types::ISO8601DateTime, null: true
  field :creator_type, String, null: true
  field :creator, Types::UserType, null: true

  field :link_target, String, null: true
  field :source_id, ID, null: true
  field :source_type, String, null: true
  field :stripped_body, String, null: true
  field :format, String, null: true
  field :asset, Asset, null: true
  def asset
    OpenStruct.new(url: @object&.asset_url, type: @object&.asset_type)
  end
end
