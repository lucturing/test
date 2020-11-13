module Types
  class BudgetTrackingType < BaseObject
    field :id, ID, null: true
    field :grouping, String, null: true
    field :frequency, String, null: true
    field :range_start, String, null: true
    field :range_end, String, null: true
    field :budget_amount_in_cents, Integer, null: true
    field :budget_set_by_user, Boolean, null: true
    field :amount_in_cents, Integer, null: true
    field :segments, [Types::BudgetTrackingSegmentType], null: true
  end
end
