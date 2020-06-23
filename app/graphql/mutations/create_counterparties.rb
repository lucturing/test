module Mutations
  class CreateCounterparties < BaseMutation
    description 'Creates a counterparty from Plaid Link data for external in/out transfers'

    argument :metadata_json, String, required: true

    field :counterparties, [Types::CounterpartyType], null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(metadata_json:)
      unless current_user
        return(
          OpenStruct.new(
            counterparties: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      handler =
        PlaidApi::LinkCounterpartyHandler.new(
          params: JSON.parse(metadata_json), user: current_user
        )
      handler.process
      OpenStruct.new(counterparties: handler.counterparties, errors: [])
    end
  end
end
