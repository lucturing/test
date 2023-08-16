module Mutations
  class CreatePaycheckRule < BaseMutation
    description 'Creates an automation rule'

    argument :paycheck_id,
             ID,
             required: false,
             description:
               'DEPRECATED - The ID of the paycheck were creating a rule for'
    argument :automation_id,
             ID,
             required: false,
             description: 'The ID of the automation we are creating a rule for'
    argument :disbursements,
             [Types::Input::DisbursementInputType],
             required: false,
             description: 'A collection of any disbursements for the rule'

    field :paycheck_rule,
          Types::AutomationRuleType,
          null: true,
          description: 'DEPRECATED'
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      Mutations::CreateAutomationRule
        .new(object: nil, field: nil, context: context)
        .resolve(**args)
    end
  end
end
