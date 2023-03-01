module PlaidApi
  class Liabilities < Base
    def retrieve(access_token:)
      request = Plaid::LiabilitiesGetRequest.new({ access_token: access_token })
      client.liabilities_get(request)
    end

    def reset_sandbox_login(token:, plaid_client: 'zeta')
      request = Plaid::SandboxItemResetLoginRequest.new({ access_token: token })
      client.sandbox_item_reset_login(request)
    end
  end
end
