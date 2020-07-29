module Types
  class SpendOverTimeType < BaseObject
    field :segments, [Types::SpendOverTimeSegmentType], null: true
    field :errors, [Types::ErrorType], null: true
  end
end
