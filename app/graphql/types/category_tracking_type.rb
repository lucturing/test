module Types
  class CategoryTrackingType < BaseObject
    description 'A category the user can use'

    field :id, ID, null: true
    field :amount_in_cents,
          Integer,
          null: true, description: 'The amount to track to'
    field :scope,
          String,
          null: true,
          description:
            'The time-based scope of the tracking, e.g. month or week'
    field :creator,
          Types::UserType,
          null: true, description: 'Who first created it'
    field :last_editor,
          Types::UserType,
          null: true, description: 'Who last edited it'
    field :category,
          Types::CategoryType,
          null: true, description: 'The category it belongs to'
  end
end
