module Mutations
  class EditPaycheckRule < BaseMutation
    description 'Edits a rule automation for a paycheck'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the paycheck rule being edited'
    argument :disbursements,
             [Types::Input::DisbursementInputType],
             required: false,
             description: 'A collection of any disbursements for the rule'

    field :paycheck_rule, Types::PaycheckRuleType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, disbursements: [])
      unless current_user
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      unless disbursements.present?
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            errors: [
              error_response(
                'disbursements',
                'must be an array of disbursements to distribute to'
              )
            ]
          )
        )
      end

      paycheck_rule = current_user.paycheck_rules.find_by(id: id)

      unless paycheck_rule
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      editor =
        PaycheckRules::Editor.new(
          paycheck_rule: paycheck_rule,
          disbursements: disbursements.map(&:to_h),
          editor: current_user
        )

      editor.process

      OpenStruct.new(
        paycheck_rule:
          if editor.paycheck_rule.persisted? && editor.errors.empty?
            editor.paycheck_rule.reload
          else
            nil
          end,
        errors: editor.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end
