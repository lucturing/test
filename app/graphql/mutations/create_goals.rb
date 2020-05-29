module Mutations
  class CreateGoals < BaseMutation
    description 'Creates savings goals for a couple'

    argument :goals, [Types::Input::GoalInputType], required: true

    field :goals, [Types::GoalType], null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(goals:)
      unless current_user
        return(
          OpenStruct.new(
            goals: [], errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      errors = []
      created = []
      goals.map do |goal_data|
        creator = Goals::Creator.new(data: goal_data.to_h, user: current_user)
        creator.create
        if creator.goal.persisted?
          created << creator.goal
        else
          errors << creator.errors
        end
      end

      return(
        OpenStruct.new(
          goals: created,
          errors:
            errors.flatten.map { |e| error_response(e[:field], e[:error]) }
        )
      )
    end
  end
end
