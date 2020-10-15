class Types::AdminCxAttachmentType < Types::BaseObject
  field :id, ID, null: true
  field :file_name, String, null: true
  field :creator, [Types::AdminType], null: true
  def creator
    @object.admin
  end
end
