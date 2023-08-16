module Mutations
  class EditAutomationRule < BaseMutation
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

      automation_rule = current_user.automation_rules.find_by(id: id)

      unless automation_rule
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            automation_rule: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      editor =
        AutomationRules::Editor.new(
          automation_rule: automation_rule,
          disbursements: disbursements.map(&:to_h),
          editor: current_user
        )

      editor.process
      rule =
        if editor.automation_rule.persisted? && editor.errors.empty?
          editor.automation_rule.reload
        else
          nil
        end

      OpenStruct.new(
        paycheck_rule: rule,
        automation_rule: rule,
        errors: editor.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end
