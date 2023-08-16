module Mutations
  class DeletePaycheckRule < BaseMutation
    description 'Archives an automation rule'

    argument :paycheck_rule_id,
             ID,
             required: false,
             description:
               'DEPRECATED - The ID of the automation rule being edited'
    argument :automation_rule_id,
             ID,
             required: false,
             description: 'The ID of the automation rule being edited'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(paycheck_rule_id: nil, automation_rule_id: nil)
      Mutations::DeleteAutomationRule
        .new(object: nil, field: nil, context: context)
        .resolve(
          paycheck_rule_id: paycheck_rule_id,
          automation_rule_id: automation_rule_id
        )
    end
  end
end
