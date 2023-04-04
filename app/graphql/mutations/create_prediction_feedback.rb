module Mutations
  class CreatePredictionFeedback < BaseMutation
    description 'Records feedback about a prediction we made.'

    argument :possible_tran_id, ID, required: true
    argument :owner_id, ID, required: false
    argument :frequency, String, required: false
    argument :first_date, GraphQL::Types::ISO8601Date, required: false
    argument :second_date, GraphQL::Types::ISO8601Date, required: false
    argument :first_day, Int, required: false
    argument :second_day, Int, required: false
    argument :should_archive, Boolean, required: false

    field :possible_tran, Types::TransactionType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      possible_tran_id:,
      owner_id: nil,
      frequency: nil,
      first_date: nil,
      second_date: nil,
      first_day: nil,
      second_day: nil,
      should_archive: false
    )
      unless current_user
        return(
          OpenStruct.new(
            possible_tran: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      possible_tran =
        PossibleTran.find_by(
          id: possible_tran_id,
          account: current_user.accounts
        )

      unless possible_tran
        return(
          OpenStruct.new(
            possible_tran: nil,
            errors: [error_response('possible_tran_id', 'could not be found.')]
          )
        )
      end

      pf =
        PredictionFeedback.create(
          possible_tran: possible_tran,
          prediction_item: possible_tran.prediction_item,
          user_id: current_user.id,
          response: {
            owner_id: owner_id,
            frequency: frequency,
            should_archive: should_archive,
            first_date: first_date,
            second_date: second_date,
            first_day: first_day,
            second_day: second_day
          }
        )

      if pf.persisted?
        OpenStruct.new(possible_tran: possible_tran, errors: [])
      else
        OpenStruct.new(possible_tran: possible_tran, errors: model_errors(pf))
      end
    end
  end
end
