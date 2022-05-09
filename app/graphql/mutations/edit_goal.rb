module Mutations
  class EditGoal < BaseMutation
    description 'Edits a savings goal for a couple'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the goal being edited'
    argument :nickname,
             String,
             required: false,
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
    argument :completed,
             Boolean,
             required: false,
             description: 'If the goal is being marked as complete/incomplete'
    argument :autosave_after_completion,
             Boolean,
             required: false,
             description:
               'Whether funds should continue to be moved into the goal after completion'

    field :goal, Types::GoalType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, **args)
      unless current_user
        return(
          OpenStruct.new(
            goal: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      goal = current_user.goals.find_by(id: id)
      %i[
        nickname
        emoji
        goal_type
        target_amount_in_cents
        target_date
      ].map { |attr| goal.send("#{attr}=", args[attr]) if args[attr].present? }

      if args[:completed] == true
        goal.mark_complete
      elsif args[:completed] == false
        goal.mark_incomplete
      end

      if args[:autosave_after_completion].present?
        unless goal.autosave_after_completed == args[:autosave_after_completion]
          goal.update(
            autosave_after_completed: args[:autosave_after_completion]
          )
        end
      end

      goal.save

      return OpenStruct.new(goal: goal, errors: [])
    end
  end
end
