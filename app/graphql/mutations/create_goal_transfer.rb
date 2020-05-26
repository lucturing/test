module Mutations
  class CreateGoalTransfer < BaseMutation
    description 'Transfers allocated funds from one goal to another'

    argument :source_goal_id, ID, required: true
    argument :target_goal_id, ID, required: true
    argument :amount_in_cents, Integer, required: true

    field :source_goal, Types::GoalType, null: true
    field :target_goal, Types::GoalType, null: true
    field :network_transfer, Types::NetworkTransferType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(source_goal_id:, target_goal_id:, amount_in_cents:)
      base_error = { source_goal: nil, target_goal: nil, network_transfer: nil }
      unless current_user
        return(
          OpenStruct.new(
            base_error.merge(
              errors: [error_response('user', 'must be signed in')]
            )
          )
        )
      end

      source = current_user.goals.find_by(id: source_goal_id)

      unless source
        return(
          OpenStruct.new(
            base_error.merge(
              errors: [error_response('source_goal_id', 'could not be found')]
            )
          )
        )
      end

      target = current_user.goals.find_by(id: target_goal_id)

      unless target
        return(
          OpenStruct.new(
            base_error.merge(
              errors: [error_response('target_goal_id', 'could not be found')]
            )
          )
        )
      end

      unless amount_in_cents.to_i > 0
        return(
          OpenStruct.new(
            base_error.merge(
              errors: [
                error_response('amount_in_cents', 'must be greater than 0')
              ]
            )
          )
        )
      end

      unless source.balance_in_cents >= amount_in_cents
        return(
          OpenStruct.new(
            base_error.merge(
              errors: [
                error_response('source_goal_id', 'has insufficient funds')
              ]
            )
          )
        )
      end

      transfer =
        NetworkTransfer.create(
          source: source,
          target: target,
          initiator: current_user,
          amount_in_cents: amount_in_cents
        )

      unless transfer.persisted?
        return OpenStruct.new(base_error.merge(errors: model_errors(transfer)))
      end

      if transfer.process
        return(
          OpenStruct.new(
            source_goal: source.reload,
            target_goal: target.reload,
            network_transfer: transfer,
            errors: []
          )
        )
      else
        return(
          OpenStruct.new(
            base_error.merge(
              errors: [error_response('transfer', 'could not be completed')]
            )
          )
        )
      end
    end
  end
end
