module Mutations
  class CreatePaycheck < BaseMutation
    description 'Creates a paycheck schema'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account'
    argument :active,
             Boolean,
             required: false,
             description: 'If this paycheck should be active'
    argument :amount_in_cents,
             Int,
             required: true,
             description: 'The amount paid on each instance of a paycheck'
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
    argument :owner_id,
             ID,
             required: false,
             description: 'The ID of the user that owns this paycheck'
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
    argument :recurring_stream_id,
             ID,
             required: false,
             description:
               'The ID recurring item stream that spawned this paycheck'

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

      if creator.errors.empty? && creator.paycheck.persisted?
        return OpenStruct.new(paycheck: creator.paycheck, errors: [])
      end

      OpenStruct.new(
        paycheck: creator.paycheck.persisted? ? creator.paycheck : nil,
        errors: creator.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end
