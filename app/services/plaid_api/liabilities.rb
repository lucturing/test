module PlaidApi
  class Liabilities < Base
    def retrieve(access_token:)
      liabilities_api.get(access_token)
    end
  end
end
