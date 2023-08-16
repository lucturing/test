module Mutations
  class DeleteAutomationRule < BaseMutation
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
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      automation_rule =
        current_user.automation_rules.find_by(
          id: automation_rule_id || paycheck_id
        )

      unless automation_rule
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('automation_rule_id', 'could not be found')]
          )
        )
      end

      destroyer =
        AutomationRules::Destroyer.new(
          automation_rule: automation_rule,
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
