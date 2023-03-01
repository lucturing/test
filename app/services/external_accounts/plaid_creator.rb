module ExternalAccounts
  class PlaidCreator
    attr_reader :params, :user, :external_account

    def initialize(params:, user:)
      @params = OpenStruct.new(params)
      @user = user
      @external_account = nil
      raise Exception.new('User must be present') unless user.present?
    end

    def handled?
      external_account.persisted?
    end

    def process
      wr = WebhookRecord.create(source: 'plaid', params: params)
      existing = ExternalAccount.find_by(plaid_id: params.account['id'])
      return @external_account = existing if existing

      @external_account = create_from_params

      wr.update(processed_at: Time.now.utc)
      external_account
    end

    def create_from_params
      institution = OpenStruct.new(params.institution)
      account_data = OpenStruct.new(params.account)
      acc =
        ExternalAccount.create!(
          name: account_data.name,
          account_type: account_data.subtype,
          mask: account_data.mask,
          plaid_institution_id: institution.institution_id,
          plaid_public_token: access_token.present? ? nil : params.public_token,
          plaid_access_token: access_token,
          plaid_id: account_data.id,
          linked: true,
          creator_id: user.id
        )
      if acc.persisted?
        request =
          Plaid::ItemWebhookUpdateRequest.new(
            {
              access_token: access_token,
              webhook: ENV.fetch('PLAID_CALLBACK_URL')
            }
          )
        response =
          PlaidApi::Base
            .new(keyset: acc.plaid_client)
            .client
            .item_webhook_update(request)

        acc.update(plaid_webhook_id: response.item.item_id)
        ExternalAccounts::Updater.new(external_account: acc).update
      end
      acc
    end

    def access_token
      @access_token ||=
        PlaidApi::TokenExchanger
          .new(keyset: 'zeta')
          .exchange_public_token(public_token: params.public_token)
    end
  end
end
