module Types
  class SpendOverTimeSegmentType < BaseObject
    field :date, String, null: true
    field :amount_in_cents, Int, null: true
  end
end
