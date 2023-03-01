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
    end
  end
end
