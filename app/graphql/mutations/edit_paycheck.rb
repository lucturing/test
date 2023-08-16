module Mutations
  class EditPaycheck < BaseMutation
    description 'Edits an automation schema'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the automation youre editing'
    argument :amount_in_cents,
             Int,
             required: true,
             description: 'The amount paid on each instance of a automation'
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
    argument :active,
             Boolean,
             required: false,
             description: 'If this automation should be active'
    argument :owner_id,
             ID,
             required: false,
             description: 'The ID of the user that owns this automation'

    field :paycheck,
          Types::AutomationType,
          null: true,
          description: 'DEPRECATED'
    field :automation, Types::AutomationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, **args)
      Mutations::EditAutomation
        .new(object: nil, field: nil, context: context)
        .resolve(id: id, **args)
    end
  end
end
