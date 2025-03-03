module Mutations
  class CreateExternalAccounts < BaseMutation
    description 'Creates N external accounts from Plaid Link data'

    argument :metadata_json, String, required: true

    field :external_accounts, [Types::ExternalAccountType], null: true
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
      WebhookRecord.create(source: 'link-plaid-liabilities',
                           params: metadata_json,
                           processed_at: Time.current)

      data_set = JSON.parse(metadata_json)
      public_token = data_set['public_token']

      unless public_token
        return(
          OpenStruct.new(
            external_account: nil,
            errors: [error_response('metadata_json', 'public token is null')]
          )
        )
      end

      unless data_set['accounts'] && data_set['accounts'].any?
        return(
          OpenStruct.new(
            external_account: nil,
            errors: [error_response('metadata_json',
                                    'accounts is null or empty')]
          )
        )
      end

      access_token = PlaidApi::TokenExchanger.new(keyset: 'zeta').exchange_public_token(public_token:)

      external_accounts = []

      data_set['accounts'].each do |data|
        handler =
          ExternalAccounts::PlaidCreator.new(
            params: {
              account: data,
              institution: data_set['institution'],
              public_token:
            },
            user: current_user,
            access_token:,
            enroll_in_plaid_webhooks: false
          )
        handler.process
        if handler.external_account.persisted?
          external_accounts << handler.external_account
          log_event(
            name: 'external-account-created',
            source: 'Mutations::CreateExternalAccount',
            data: {
              id: handler.external_account.id
            }
          )
        else
          log_event(
            name: 'external-account-creation-failed',
            source: 'Mutations::CreateExternalAccount',
            data: {
              data:,
              errors: handler.external_account.errors.full_messages
            }
          )
        end
      end

      webhook_request =
        Plaid::ItemWebhookUpdateRequest.new(
          {
            access_token:,
            webhook: ENV.fetch('PLAID_CALLBACK_URL')
          }
        )
      response = PlaidApi::Base.new.client.item_webhook_update(webhook_request)

      external_accounts.map do |ea|
        ea.update(plaid_webhook_id: response.item.item_id)
      end

      OpenStruct.new(external_accounts:, errors: [])
    end
  end
end
