class Types::AdminNoteType < Types::BaseObject
  field :id, ID, null: true
  field :creator, Types::Union::CommentCreatorType, null: true
  field :creator_type, String, null: true
  field :creator_id, ID, null: true
  field :created_at, String, null: true
  def created_at
    @object.created_at.iso8601
  end

  field :source, Types::Union::AdminNoteSourceType, null: true
  field :source_id, ID, null: true
  field :source_type, String, null: true

  field :body, String, null: true
end
