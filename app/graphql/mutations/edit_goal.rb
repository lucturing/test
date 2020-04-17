module Mutations
  class CreateGoals < BaseMutation
    description "Creates savings goals for a couple"

    argument :id, ID, required: true, description: 'The ID of the goal being edited'
    argument :nickname, String, required: false, description: "The goal's nickname"
    argument :goal_type, Types::Enum::GoalType, required: false, description: "The goal's type"
    argument :target_amount_in_cents, Integer, required: false, description: 'The target amount of the goal'
    argument :target_date, Integer, required: false, description: 'The target date to have met the goal by'

    # Auto save fields
    argument :autosave, Boolean, required: false, description: 'Whether this goal should have auto-savings transfers'
    argument :auto_amount_in_cents, Integer, required: false, description: 'The amount that should be auto-saved'
    argument :auto_frequency, Types::Enum::GoalFrequencyType, required: false, description: 'The frequency the goal should be auto saved'
    argument :auto_start_date, String, required: false, description: 'The date that autosaving starts'
    argument :auto_day_one, Integer, required: false, description: 'The first day number of autosaving relative to the frequency. Weekly should be between 1 and 7, monthly between 1 and 31 (depending on day count)'
    argument :auto_day_two, Integer, required: false, description: 'The second day number of autosaving relative to the frequency (2x only). Should between 1 and 31 (depending on day count in the month)'
    argument :auto_month_one, Integer, required: false, description: 'The month number for the first day when needed for autosaving. Between 1-12'
    argument :auto_month_two, Integer, required: false, description: 'The month number for the second day when needed for autosaving. Between 1-12'

    field :goals, [Types::GoalType], null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, **args)
      return OpenStruct.new(
        goals: [],
        errors: [error_response('user', 'must be signed in')],
      ) unless current_user

      goal = current_user.goals.find_by(id: id)
      %i(
        auto_amount_in_cents auto_start_date autosave nickname goal_type
        target_amount_in_cents target_date
      ).map do |attr|
        goal.send("#{attr}=", args[attr]) if args[attr].present?
      end



      return OpenStruct.new(
        goals: created,
        errors: errors.flatten.map{ |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end