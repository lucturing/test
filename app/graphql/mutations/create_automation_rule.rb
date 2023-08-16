module Mutations
  class CreateAutomationRule < BaseMutation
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
    field :automation_rule, Types::AutomationRuleType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(paycheck_id: nil, automation_id: nil, disbursements: [])
      unless current_user
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            automation_rule: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      unless disbursements.present?
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            automation_rule: nil,
            errors: [
              error_response(
                'disbursements',
                'must be an array of disbursements to distribute to'
              )
            ]
          )
        )
      end

      automation =
        current_user.automations.find_by(id: automation_id || paycheck_id)

      unless automation
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            automation_rule: nil,
            errors: [error_response('automation_id', 'could not be found')]
          )
        )
      end

      creator =
        AutomationRules::Creator.new(
          automation: automation,
          disbursements: disbursements.map(&:to_h),
          creator: current_user
        )

      creator.process

      OpenStruct.new(
        paycheck_rule:
          creator.automation_rule.persisted? ? creator.automation_rule : nil,
        automation_rule:
          creator.automation_rule.persisted? ? creator.automation_rule : nil,
        errors: creator.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end
