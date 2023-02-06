class Types::AssetType < ::Types::BaseObject
  field :id, ID, null: true
  field :url, String, null: true do
    argument :max_size, Integer, required: false
  end

  def url(max_size: nil)
    if max_size.present?
      @object.url(width: max_size, height: max_size)
    else
      @object.url
    end
  end
  field :asset_url, String, null: true
  def asset_url
    @object.url
  end
  field :cdn_url, String, null: true
  def cdn_url
    @object.try(:cdn_short_url) || @object.cdn_url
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
