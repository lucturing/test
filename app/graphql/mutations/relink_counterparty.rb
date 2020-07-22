module Mutations
  class RelinkCounterparty < BaseMutation
    description 'Relink a counterparty with Plaid'

    argument :id, ID, required: true
    argument :metadata_json, String, required: true

    field :counterparty, Types::CounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(metadata_json:, id:)
      unless current_user
        return(
          OpenStruct.new(
            counterparties: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      data = JSON.parse(metadata_json)
      data['counterparty_id'] = id
      handler =
        PlaidApi::RelinkCounterpartyHandler.new(
          params: data, user: current_user
        )
      handler.process
      OpenStruct.new(counterparty: handler.counterparty, errors: [])
    end
  end
end
