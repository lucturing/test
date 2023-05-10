module Mutations
  class CreatePaycheckRule < BaseMutation
    description 'Creates an automation rule for a paycheck'

    argument :paycheck_id,
             ID,
             required: true,
             description: 'The ID of the paycheck were creating a rule for'
    argument :disbursements,
             [Types::Input::DisbursementInputType],
             required: false,
             description: 'A collection of any disbursements for the rule'

    field :paycheck_rule, Types::PaycheckRuleType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(paycheck_id:, disbursements: [])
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

      paycheck = current_user.paychecks.find_by(id: paycheck_id)

      unless paycheck
        return(
          OpenStruct.new(
            paycheck_rule: nil,
            errors: [error_response('paycheck_id', 'could not be found')]
          )
        )
      end

      creator =
        PaycheckRules::Creator.new(
          paycheck: paycheck,
          disbursements: disbursements.map(&:to_h),
          creator: current_user
        )

      creator.process

      OpenStruct.new(
        paycheck_rule:
          creator.paycheck_rule.persisted? ? creator.paycheck_rule : nil,
        errors: creator.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end
