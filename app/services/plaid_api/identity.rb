module PlaidApi
  class Identity < Base
    attr_reader :token, :response

    def initialize(token:, keyset: 'zeta')
      @token = token
      @keyset = keyset
    end

    def fetch
      request = Plaid::IdentityGetRequest.new({ access_token: token })
      @response =
        begin
          client.identity_get(request)
        rescue Plaid::ApiError => error
          e = PlaidApi::ApiError.new(error: error)
          OpenStruct.new(accounts: [])
        end
      begin
        response.accounts
      rescue StandardError
        []
      end
    end
  end
end
