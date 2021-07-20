module Mutations
  class CreateCounterparties < BaseMutation
    description 'Creates a counterparty from Plaid Link data for external in/out transfers'

    argument :metadata_json, String, required: true
    argument :account_id,
             ID,
             required: false,
             description:
               '[Deprecated] Counterparties now live across accounts the user has access to'

    field :counterparties, [Types::CounterpartyType], null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(metadata_json:, account_id: nil)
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
          params: JSON.parse(metadata_json),
          user: current_user
        )
      handler.process

      if handler.counterparties.present?
        log_event(
          name: 'counterparties-created',
          source: 'Mutations::CreateCounterparties',
          data: {
            id: handler.counterparties.first.id
          }
        )
      end

      OpenStruct.new(counterparties: handler.counterparties, errors: [])
    end
  end
end
