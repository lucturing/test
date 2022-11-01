module Types
  class CategoryType < BaseObject
    description 'A category the user can use'

    field :id, ID, null: true
    field :name, String, null: true
    field :frequently_used, Boolean, null: true
    field :grouping, String, null: true
    field :hashtag, String, null: true
    field :custom, Boolean, null: true
    field :team_id, ID, null: true
    field :relationship_id,
          ID,
          null: true,
          deprecation_reason: 'Categories now belong to Teams.'
    field :relationship,
          Types::RelationshipType,
          null: true,
          deprecation_reason: 'Categories now belong to Teams.'

    field :category_trackings, [Types::CategoryTrackingType], null: true
  end
end
