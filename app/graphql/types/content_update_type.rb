class Types::ContentUpdateType < Types::BaseObject
  field :id, ID, null: true
  field :title, String, null: true
  field :body, String, null: true
  field :image_url, String, null: true
  field :cta_text, String, null: true
  field :cta_location, String, null: true
end
