class Types::AdminCxEmailType < Types::BaseObject
  field :id, ID, null: true
  field :to, String, null: true
  field :from, String, null: true
  field :subject, String, null: true
  field :direction, String, null: true
  field :content, String, null: true
  field :ctx, String, null: true
  def ctx
    @object.context
  end
  field :created_at, String, null: true
  def created_at
    @object.created_at&.iso8601
  end
  field :delivered_at, String, null: true
  def delivered_at
    @object.delivered_at&.iso8601
  end

  field :sender, [Types::AdminType], null: true
  field :archiver, Types::AdminType, null: true
  field :archived_at, String, null: true
  def archived_at
    @object.archived_at&.iso8601
  end

  field :conversation, Types::AdminConversationType, null: true
  field :replies, [Types::AdminCxEmailType], null: true

  field :attachments, [Types::AdminCxAttachmentType], null: true
  def attachments
    @object.cx_attachments
  end
end
