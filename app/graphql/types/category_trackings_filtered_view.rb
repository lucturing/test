module Types
  class CategoryTrackingsFilteredView < BaseObject
    description 'A users category trackings segmented by scope'

    field :id, ID, null: true
    field :week, [Types::CategoryTrackingType], null: true
    field :month, [Types::CategoryTrackingType], null: true
  end
end
