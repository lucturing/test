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
    argument :clear_target_date,
             Boolean,
             required: false,
             description: 'If this request should clear the target date'
    argument :completed,
             Boolean,
             required: false,
             description: 'If the goal is being marked as complete/incomplete'
    argument :autosave_after_completed,
             Boolean,
             required: false,
             description:
               'Whether funds should continue to be moved into the goal after completion'
    argument :skip_milestone_notifications,
             Boolean,
             required: false,
             description: 'Whether we should notify at milestone points or not'
    argument :skip_partner_notifications,
             Boolean,
             required: false,
             description:
               'Whether we should skip notifying the partner when the target date or amount changes'

    field :goal, Types::GoalType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, skip_partner_notifications: true, **args)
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
        autosave_after_completed
        skip_milestone_notifications
      ].map do |attr|
        # guard against nil and empty string. allows boolean true/false through, integer and strings
        next unless args[attr] != nil && args[attr] != ''
        goal.send("#{attr}=", args[attr])
      end

      goal.target_date = nil if args[:clear_target_date]

      if args[:completed] == true
        goal.mark_complete
      elsif args[:completed] == false
        goal.mark_incomplete
      end

      goal.save

      unless skip_partner_notifications
        ActivityEvent.create(
          event: Activity::Goals::GoalUpdated::EVENT,
          user: current_user,
          meta: {
            id: goal.id
          }
        )
      end

      return OpenStruct.new(goal: goal, errors: [])
    end
  end
end
