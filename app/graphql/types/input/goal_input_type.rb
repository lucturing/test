module Types
  module Input
    class GoalInputType < Types::BaseInputObject
      argument :nickname, String, required: true, description: "The goal's nickname"
      argument :goal_type, String, required: false, description: "The goal's type"
      argument :target_amount_in_cents, Integer, required: true
      argument :target_date, Integer, required: true

      # Auto save fields
      argument :autosave, Boolean, required: false
      argument :auto_amount_in_cents, Integer, required: false
      argument :auto_frequency, String, required: false
      argument :auto_start_date, String, required: false
      argument :auto_day_one, Integer, required: false
      argument :auto_day_two, Integer, required: false
      argument :auto_month_one, Integer, required: false
      argument :auto_month_two, Integer, required: false
    end
  end
end
