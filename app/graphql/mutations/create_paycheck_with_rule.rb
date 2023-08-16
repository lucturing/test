module Mutations
  class CreatePaycheckWithRule < BaseMutation
    description 'Creates an automation and rule automation'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account'
    argument :active,
             Boolean,
             required: false,
             description: 'If this automation should be active'
    argument :amount_in_cents,
             Integer,
             required: true,
             description: 'The amount of the automation in cents'
    argument :name,
             String,
             required: true,
             description: 'The name of your automation'
    argument :starts_on,
             GraphQL::Types::ISO8601Date,
             required: true,
             description: 'The date your automation starts'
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
             description: 'The ID of the user that owns this automation'
    argument :recurring_stream_id,
             ID,
             required: false,
             description:
               'The ID recurring item stream that spawned this automation'
    argument :paycheck_id_to_replace,
             ID,
             required: false,
             description:
               'DEPRECATED - The ID of an existing automation that this one will replace'
    argument :automation_id_to_replace,
             ID,
             required: false,
             description:
               'The ID of an existing automation that this one will replace'
    argument :disbursements,
             [Types::Input::DisbursementInputType],
             required: false,
             description: 'A collection of any disbursements for the rule'

    field :paycheck,
          Types::AutomationType,
          null: true,
          description: 'DEPRECATED'
    field :automation, Types::AutomationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      Mutations::CreateAutomationWithRule
        .new(object: nil, field: nil, context: context)
        .resolve(**args)
    end
  end
end
