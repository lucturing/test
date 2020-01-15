module TypeMutators
  class Account
    def self.present(obj)
      {
        "id" => obj.id.to_s,
        "lastFour" => obj.last_four,
        "balance" => obj.balance,
        "balanceWithoutPending" => obj.balance_without_pending,
        "cards" => [],
        "initiallyFundedAt" => obj.initially_funded_at&.iso8601,
        "productName" => obj.product.name
      }
    end
  end
end