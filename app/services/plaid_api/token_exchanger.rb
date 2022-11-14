module PlaidApi
  class TokenExchanger < Base
    def exchange_public_token(public_token:)
      return nil unless public_token.present?
      exchanged = public_token_api.exchange(public_token)['access_token']
      exchanged.to_s.include?('access-') ? exchanged : nil
    end

    def get_public_token(access_token:)
      public_token_api.create(access_token)['public_token']
    rescue ::Plaid::InvalidInputError,
           ::Plaid::InvalidRequestError,
           ::Plaid::ItemError => e
      # notify_sentry(e) unless e.error_code == 'INVALID_FIELD' && access_token.to_s.empty?
      nil
    end
  end
end
