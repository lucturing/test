module PlaidApi
  class Auth < Base
    def ach_data_for_counterparty(counterparty:)
      response =
        retrieve(
          access_token: counterparty.plaid_access_token,
          keyset: counterparty.keyset
        )
      (response.dig('numbers', 'ach') || []).select do |account_data|
        account_data['account_id'] == counterparty.plaid_account_id
      end.first || {}
    end

    def retrieve(access_token:, keyset: 'radius')
      auth_api(keyset: keyset).get(access_token)
    rescue Plaid::ItemError => e
      return OpenStruct.new
    end

    def data_for(access_token:, account_id:)
      response = retrieve(access_token: access_token)
      return nil unless response&.accounts
      response.accounts.select { |a| a.account_id == account_id }.first
    end

    def get_public_token(access_token:, keyset: 'radius')
      public_token_api(keyset: keyset).create(access_token)['public_token']
    rescue ::Plaid::InvalidRequestError, ::Plaid::ItemError => e
      nil
    end

    def reset_sandbox_login(token:, keyset: 'radius')
      sandbox_item_api(keyset: keyset).reset_login(token)
    end

    def delete(access_token:, keyset: 'radius')
      item_api(keyset: keyset).remove(access_token)
    rescue *RESCUABLE => e
      if e.error_code == 'INVALID_ACCESS_TOKEN'
        return true
      else
        return false
      end
    end
  end
end
