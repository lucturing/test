class Types::AssetType < ::Types::BaseObject
  field :id, ID, null: true
  field :url, String, null: true
  field :deleted, Boolean, null: true
  field :type, String, null: true
  def type
    @object.try(:type) || @object.format
  end
  field :note, String, null: true
end
