module PlaidApi
  class Auth < Base
    def ach_data_for_counterparty(counterparty:)
      response = retrieve(access_token: counterparty.plaid_access_token)
      (response&.numbers&.ach || []).select do |account_data|
        account_data.account_id == counterparty.plaid_account_id
      end.first || OpenStruct.new
    end

    def retrieve(access_token:)
      request =
        Plaid::AuthGetRequest.new(
          { access_token: access_token, client_id: client_id, secret: secret }
        )
      client.auth_get(request)
    end

    def data_for(access_token:, account_id:)
      response = retrieve(access_token: access_token)
      return nil unless response&.accounts
      response.accounts.select { |a| a.account_id == account_id }.first
    rescue Plaid::ApiError => e
      error = PlaidApi::ApiError.new(error: e)
      if error.no_accounts?
        return OpenStruct.new
      else
        raise e
      end
    end

    def reset_sandbox_login(token:)
      request = Plaid::SandboxItemResetLoginRequest.new({ access_token: token })
      client.sandbox_item_reset_login(request)
    end

    def delete(access_token:)
      request =
        Plaid::ItemRemoveRequest.new(
          { access_token: access_token, client_id: client_id, secret: secret }
        )
      client.item_remove(request)
    rescue Plaid::ApiError => error
      e = PlaidApi::ApiError.new(error: e)
      if e.invalid_access_token? || e.item_removed?
        true
      else
        raise error
      end
    end
  end
end
