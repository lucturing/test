module Mutations
  class EditGoal < BaseMutation
    description 'Edits a savings goal for a couple'

    argument :id,
             ID,
             required: true, description: 'The ID of the goal being edited'
    argument :nickname,
             String,
             required: false, description: "The goal's nickname"
    argument :goal_type,
             Types::Enum::GoalType,
             required: false, description: "The goal's type"
    argument :target_amount_in_cents,
             Integer,
             required: false, description: 'The target amount of the goal'
    argument :target_date,
             Integer,
             required: false,
             description: 'The target date to have met the goal by'
    argument :completed,
             Boolean,
             required: false,
             description: 'If the goal is being marked as complete/incomplete'

    # Auto save fields
    argument :autosave,
             Boolean,
             required: false,
             description: 'Whether this goal should have auto-savings transfers'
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
             required: false, description: 'The date that autosaving starts'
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

    field :goal, Types::GoalType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, **args)
      unless current_user
        return(
          OpenStruct.new(
            goal: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      goal = current_user.goals.find_by(id: id)
      %i[
        auto_amount_in_cents
        auto_start_date
        autosave
        nickname
        goal_type
        target_amount_in_cents
        target_date
      ].map do |attr|
        if attr == :autosave ? args[attr] != nil : args[attr].present?
          goal.send("#{attr}=", args[attr])
        end
      end

      if args[:completed] == true
        goal.mark_complete
      elsif args[:completed] == false
        goal.mark_incomplete
      end

      goal.save

      if should_validate_autosave(goal, args)
        new_freq = args[:auto_frequency]
        attrs =
          goal.attributes.except(:id, :created_at, :updated_at).merge(args)
        creator =
          Goals::Creator.new(
            user: current_user,
            data: attrs,
            skip_autosave_validation_check: true
          )
        creator.validate_autosave
        if creator.errors.present?
          return(
            OpenStruct.new(
              goal: goal,
              errors:
                creator.errors.map { |e| error_response(e[:field], e[:error]) }
            )
          )
        else
          goal.update(
            auto_frequency: args[:auto_frequency],
            auto_day_one: args[:auto_day_one],
            auto_day_two: args[:auto_day_two],
            auto_month_one: args[:auto_month_one],
            auto_month_two: args[:auto_month_two]
          )
        end
      end

      return OpenStruct.new(goal: goal, errors: [])
    end

    def should_validate_autosave(goal, args)
      %i[
        auto_frequency
        auto_day_one
        auto_day_two
        auto_month_one
        auto_month_two
      ].map do |attr|
        args[attr] && args[attr] != goal.send(attr) ? true : false
      end.include?(true)
    end
  end
end
