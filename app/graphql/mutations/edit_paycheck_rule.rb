module Mutations
  class EditPaycheckRule < BaseMutation
    description 'Edits a rule automation for an automation'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the automation rule being edited'
    argument :disbursements,
             [Types::Input::DisbursementInputType],
             required: false,
             description: 'A collection of any disbursements for the rule'

    field :paycheck_rule,
          Types::AutomationRuleType,
          null: true,
          description: 'DEPRECATED'
    field :automation_rule, Types::AutomationRuleType, null: true

    field :errors, [Types::ErrorType], null: true

    def resolve(id:, disbursements: [])
      Mutations::EditAutomationRule
        .new(object: nil, field: nil, context: context)
        .resolve(id: id, disbursements: disbursements)
    end
  end
end
