module ExternalAccounts
  class PlaidCreator
    attr_reader :params, :user, :external_account, :enroll_in_plaid_webhooks

    def initialize(params:,
                   user:,
                   access_token: nil,
                   enroll_in_plaid_webhooks: true)
      @params = OpenStruct.new(params)
      @user = user
      @external_account = nil
      @access_token = access_token
      @enroll_in_plaid_webhooks = enroll_in_plaid_webhooks
    end

    def handled?
      external_account.persisted?
    end

    def institution
      @institution ||= OpenStruct.new(params.institution)
    end

    def account_data
      @account_data ||= OpenStruct.new(params.account)
    end

    def external_account
      @external_account ||= ExternalAccount.new(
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
    end

    def process
      if account_data.id
        existing = ExternalAccount.find_by(
          creator: user,
          plaid_id: account_data.id
        )
        return @external_account = existing if existing

      end

      return nil unless external_account.save

      ExternalAccounts::Updater.new(external_account:).update

      if enroll_in_plaid_webhooks
        request =
          Plaid::ItemWebhookUpdateRequest.new(
            {
              access_token:,
              webhook: ENV.fetch('PLAID_CALLBACK_URL')
            }
          )
        response =
          PlaidApi::Base
          .new(keyset: external_account.plaid_client)
          .client
          .item_webhook_update(request)

        external_account.update(plaid_webhook_id: response.item.item_id)
      end

      external_account
    end

    def access_token
      @access_token ||=
        PlaidApi::TokenExchanger
        .new(keyset: 'zeta')
        .exchange_public_token(public_token: params.public_token)
    end
  end
end
