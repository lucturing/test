module Types
  module Input
    class GoalInputType < Types::BaseInputObject
      argument :nickname,
               String,
               required: true,
               description: "The goal's nickname"
      argument :emoji, String, required: false, description: "The goal's emoji"
      argument :goal_type,
               Types::Enum::GoalType,
               required: false,
               description: "The goal's type"
      argument :target_amount_in_cents,
               Integer,
               required: false,
               description: 'The target amount of the goal'
      argument :target_date,
               String,
               required: false,
               description: 'The target date to have met the goal by'

      # Auto save fields
      argument :autosave,
               Boolean,
               required: false,
               description:
                 'Whether this goal should have auto-savings transfers'
      argument :auto_amount_in_cents,
               Integer,
               required: false,
               description: 'The amount that should be auto-saved'
      argument :auto_frequency,
               Types::Enum::GoalFrequencyType,
               required: false,
               description: 'The frequency the goal should be auto saved'
      argument :auto_start_date,
               String,
               required: false,
               description: 'The date that autosaving starts'
      argument :auto_day_one,
               Integer,
               required: false,
               description:
                 'The first day number of autosaving relative to the frequency. Weekly should be between 1 and 7, monthly between 1 and 31 (depending on day count)'
      argument :auto_day_two,
               Integer,
               required: false,
               description:
                 'The second day number of autosaving relative to the frequency (2x only). Should between 1 and 31 (depending on day count in the month)'
      argument :auto_month_one,
               Integer,
               required: false,
               description:
                 'The month number for the first day when needed for autosaving. Between 1-12'
      argument :auto_month_two,
               Integer,
               required: false,
               description:
                 'The month number for the second day when needed for autosaving. Between 1-12'
      argument :auto_from_id,
               ID,
               required: false,
               description: 'The ID of the source of transfers'
      argument :auto_from_type,
               ID,
               required: false,
               description: 'The class of the source of transfers'
      argument :account_id,
               ID,
               required: false,
               description: 'The ID of the account the subaccount belongs to'
    end
  end
end
