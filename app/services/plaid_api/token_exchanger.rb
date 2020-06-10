module PlaidApi
  class TokenExchanger < Base
    def exchange_public_token(public_token:)
      return nil unless public_token.present?
      exchanged = public_token_api.exchange(public_token)['access_token']
      exchanged.to_s.include?('access-') ? exchanged : nil
    end
  end
end
