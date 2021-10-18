module Mutations
  class CreateExternalAccount < BaseMutation
    description 'Creates an external account from Plaid Link data'

    argument :metadata_json, String, required: true

    field :external_account, Types::ExternalAccountType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(metadata_json:)
      unless current_user
        return(
          OpenStruct.new(
            external_account: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      handler =
        ExternalAccounts::PlaidCreator.new(
          params: JSON.parse(metadata_json),
          user: current_user
        )
      handler.process

      if handler.external_account.persisted?
        log_event(
          name: 'external-account-created',
          source: 'Mutations::CreateExternalAccount',
          data: {
            id: handler.external_account.id
          }
        )
      end

      OpenStruct.new(external_account: handler.external_account, errors: [])
    end
  end
end
