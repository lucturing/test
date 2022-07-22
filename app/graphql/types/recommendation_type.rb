module Types
  class RecommendationType < BaseObject
    description 'Recommendations to render on overview'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :title, String, null: true
    field :body, String, null: true
    field :cta_location, String, null: true
    field :img_url, String, null: true
    field :background_color, String, null: true
    field :position, Integer, null: true
  end
end
