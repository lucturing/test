class Types::AdminAccountType < Types::BaseObject
  field :id, ID, null: true
  field :mask, Int, null: true
  field :created_at, String, null: true
  def created_at
    @object.created_at&.iso8601
  end
  field :initially_funded_at, String, null: true
  def initially_funded_at
    @object.initially_funded_at&.iso8601
  end
end
