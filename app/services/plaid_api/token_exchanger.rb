module PlaidApi
  class TokenExchanger < Base
    def exchange_public_token(public_token:)
      return nil unless public_token.present?
      request =
        Plaid::ItemPublicTokenExchangeRequest.new(
          { public_token: public_token }
        )
      response = client.item_public_token_exchange(request)
      response.access_token
    rescue Plaid::ApiError => e
      error = PlaidApi::ApiError.new(error: e)
      if error.transfer_blocked?
        return nil
      else
        raise e
      end
    end
  end
end
