module PlaidApi
  class Identity < Base
    attr_reader :token, :response

    def initialize(token:, keyset:)
      @token = token
      @keyset = keyset
    end

    def fetch
      @response = identity_api.get(token)
      response && response.has_key?('accounts') ? response['accounts'] : []
    end
  end
end
