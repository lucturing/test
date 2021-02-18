module PlaidApi
  class Liabilities < Base
    def retrieve(access_token:)
      liabilities_api.get(access_token)
    rescue Plaid::ItemError => e
      return {}
    rescue Plaid::InvalidInputError => e
      return {}
    end
  end
end
