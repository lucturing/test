class Types::AssetType < ::Types::BaseObject
  field :id, ID, null: true
  field :url, String, null: true
  field :asset_url, String, null: true
  def asset_url
    @object.url
  end
  field :cdn_url, String, null: true
  def cdn_url
    @object.url(cdn: true)
  rescue ArgumentError
    @object.url
  end

  field :deleted, Boolean, null: true
  field :type, String, null: true
  def type
    @object.try(:type) || @object.format
  end
  field :asset_type, String, null: true
  def asset_type
    @object.try(:type) || @object.format
  end

  field :note, String, null: true
end
