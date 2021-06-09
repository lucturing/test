module PlaidApi
  class Liabilities < Base
    def retrieve(access_token:)
      liabilities_api.get(access_token)
    end

    def reset_sandbox_login(token:)
      sandbox_item_api(keyset: 'zeta').reset_login(token)
    end
  end
end
