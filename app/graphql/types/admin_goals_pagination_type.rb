module Types
  class AdminGoalsPaginationType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :goals, [Types::GoalType], null: true
    field :page_count, Integer, null: true
    field :total_goals, Integer, null: true
    field :goals_per_filter, Integer, null: true
  end
end
