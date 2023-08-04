module Mutations
  class CreatePaycheckWithRule < BaseMutation
    description 'Creates a paycheck and rule automation'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account'
    argument :active,
             Boolean,
             required: false,
             description: 'If this paycheck should be active'
    argument :amount_in_cents,
             Integer,
             required: true,
             description: 'The amount of the paycheck in cents'
    argument :name,
             String,
             required: true,
             description: 'The name of your paycheck'
    argument :starts_on,
             GraphQL::Types::ISO8601Date,
             required: true,
             description: 'The date your paycheck starts'
    argument :frequency,
             Types::Enum::PaycheckFrequencyType,
             required: true,
             description: 'How often you get paid'
    argument :day_one,
             Integer,
             required: true,
             description:
               'The first day number relative to the frequency. Weekly should be between 1 and 7, every_other_week, semi_monthly and monthly between 1 and 31 (depending on day count)'
    argument :day_two,
             Integer,
             required: false,
             description:
               'The second day number relative to the frequency. semi_monthly only. Should between 1 and 31 (depending on day count)'
    argument :owner_id,
             ID,
             required: false,
             description: 'The ID of the user that owns this paycheck'
    argument :recurring_stream_id,
             ID,
             required: false,
             description:
               'The ID recurring item stream that spawned this paycheck'
    argument :paycheck_id_to_replace,
             ID,
             required: false,
             description:
               'The ID of an existing paycheck that this one will replace'

    argument :disbursements,
             [Types::Input::DisbursementInputType],
             required: false,
             description: 'A collection of any disbursements for the rule'

    field :paycheck, Types::PaycheckType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            paycheck: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      creator = Paychecks::Creator.new(data: args, creator: current_user)

      creator.process

      unless creator.errors.empty? && creator.paycheck.persisted?
        return(
          OpenStruct.new(
            paycheck: nil,
            errors:
              creator.errors.map { |e| error_response(e[:field], e[:error]) }
          )
        )
      end

      rule_creator =
        PaycheckRules::Creator.new(
          paycheck: creator.paycheck,
          disbursements: args[:disbursements],
          creator: current_user
        )
      rule_creator.process

      unless rule_creator.errors.empty? && rule_creator.paycheck_rule.persisted?
        creator.paycheck.destroy

        return(
          OpenStruct.new(
            paycheck: nil,
            errors:
              rule_creator.errors.map do |e|
                error_response(e[:field], e[:error])
              end
          )
        )
      end

      OpenStruct.new(paycheck: creator.paycheck.reload, errors: [])
    end
  end
end
