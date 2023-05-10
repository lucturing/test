module Mutations
  class EditPaycheck < BaseMutation
    description 'Edits a paycheck schema'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the paycheck youre editing'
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
             description: 'If this paycheck should be active'
    argument :owner_id,
             ID,
             required: false,
             description: 'The ID of the user that owns this paycheck'

    field :paycheck, Types::PaycheckType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, **args)
      unless current_user
        return(
          OpenStruct.new(
            paycheck: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      paycheck = current_user.paychecks.find_by(id: id)

      unless paycheck
        return(
          OpenStruct.new(
            paycheck: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      editor = Paychecks::Editor.new(paycheck: paycheck, data: args)
      editor.process

      if editor.errors.empty? && editor.paycheck.persisted?
        return OpenStruct.new(paycheck: editor.paycheck, errors: [])
      end

      return(
        OpenStruct.new(
          paycheck: nil,
          errors: editor.errors.map { |e| error_response(e[:field], e[:error]) }
        )
      )
    end
  end
end
