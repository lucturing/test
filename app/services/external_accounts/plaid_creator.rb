module ExternalAccounts
  class PlaidCreator < Base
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
          account_id: user.accounts.first.id,
          creator_id: user.id
        )
      if acc.persisted?
        response =
          PlaidApi::Base
            .new(keyset: 'zeta')
            .webhook_api
            .update(access_token, ENV.fetch('PLAID_CALLBACK_URL'))
        acc.update(plaid_webhook_id: response['item']['item_id'])
        ExternalAccounts::Updater.new(external_account: acc).update
      end
      acc
    end

    def access_token
      @access_token ||=
        PlaidApi::TokenExchanger
          .new(keyset: 'zeta')
          .exchange_public_token(public_token: params.public_token)
    rescue Plaid::InvalidRequestError => e
      if e.error_message != 'public_token must be a non-empty string'
        Raven.capture_message(e.message)
      end
      nil
    end
  end
end
