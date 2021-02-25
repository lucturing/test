module Types
  class AdminPredictionItemPaginationType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :predictive_items, [Types::PredictionItemType], null: true
    field :page_count, Integer, null: true
  end
end
