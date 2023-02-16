class Types::AdminContentUpdateType < Types::BaseObject
  field :id, ID, null: true
  field :title, String, null: true
  field :body, String, null: true
  field :creator, Types::AdminType, null: true
  field :app_version, Integer, null: true
  field :image_url, String, null: true
  field :cta_text, String, null: true
  field :cta_location, String, null: true
  field :segment, String, null: true
end
