class Types::CommentReadReceiptType < Types::BaseObject
  field :id, ID, null: true

  field :read_at, String, null: true
  def read_at
    @object.read_at&.iso8601
  end

  field :user_id, ID, null: true
  field :user, Types::UserType, null: true
end
