module Mutations
  class CreateGoals < BaseMutation
    description "Creates savings goals for a couple"

    argument :goals, [Types::GoalInputType], required: true

    field :goals, Types::GoalType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(goals:)
      return OpenStruct.new(
        goals: [],
        errors: [error_response('user', 'must be signed in')],
      ) unless current_user
    end

    created = []
    goals.map do |goal_data|
      creator = Goals::Creator.new(data: goal_data, user: current_user)
      creator.create
      if creator.goal.persisted?
        created << creator.goal
      else
        errors << creator.errors
      end
    end

    return OpenStruct.new(
      goals: created,
      errors: errors.map{ |e| error_response(e[:field], e[:error]) }
    )
  end
end