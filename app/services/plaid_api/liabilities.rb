module PlaidApi
  class Liabilities < Base
    def retrieve(access_token:)
      liabilities_api.get(access_token)
    end

    def reset_sandbox_login(token:, plaid_client: 'zeta')
      sandbox_item_api.reset_login(token)
    end
  end
end
