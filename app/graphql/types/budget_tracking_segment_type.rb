module Types
  class BudgetTrackingSegmentType < BaseObject
    field :id, ID, null: true
    field :category, Types::CategoryType, null: true
    field :amount_in_cents, Integer, null: true
    field :budget_amount_in_cents, Integer, null: true
    field :budget_set_by_user, Boolean, null: true
  end
end
