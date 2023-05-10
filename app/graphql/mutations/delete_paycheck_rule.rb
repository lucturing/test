module Mutations
  class DeletePaycheckRule < BaseMutation
    description 'Archives a paycheck rule'

    argument :paycheck_rule_id,
             ID,
             required: true,
             description: 'The ID of the paycheck rule being edited'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(paycheck_rule_id:)
      unless current_user
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      paycheck_rule = current_user.paycheck_rules.find_by(id: paycheck_id)

      unless paycheck_rule
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            errors: [error_response('paycheck_rule_id', 'could not be found')]
          )
        )
      end

      destroyer =
        PaycheckRules::Destroyer.new(
          paycheck_rule: paycheck_rule,
          editor: current_user
        )

      destroyer.process

      OpenStruct.new(
        ok: destroyer.errors.blank?,
        errors:
          destroyer.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end
