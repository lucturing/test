module ExternalAccounts
  class Relinker
    attr_reader :params, :user, :obj

    def initialize(params:, user:)
      @params = OpenStruct.new(params)
      @user = user
      @obj = find_external_account
      raise Exception.new('User must be present') unless user.present?
      unless obj.present?
        raise Exception.new(
                "ExternalAccount with id #{params.obj_id} could not be found"
              )
      end
    end

    def find_external_account
      user.all_external_accounts.find_by(id: params.obj_id)
    end

    def process
      wr = WebhookRecord.create(source: 'plaid', params: params)
      at =
        PlaidApi::TokenExchanger.new.exchange_public_token(
          public_token: params.public_token,
          plaid_client: 'zeta'
        )
      obj.update(plaid_access_token: at, linked: true)
      obj
    end
  end
end
