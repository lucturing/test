module TypeMutators
  class Tran
    def self.present(t)
      {
        "id" => t.id.to_s,
        "account" => { "id" => t.account.id.to_s },
        "activityType" => t.activity_type,
        "amountInCents" => t.amount_in_cents,
        "authorizedAt" => t.authorized_at.iso8601,
        "billingAmountInCents" => t.billing_amount_in_cents,
        "billingCurrencyCode" => t.billing_currency_code,
        "description" => t.description,
        "memos" => [],
        "merchantDesc" => t.merchant_desc,
        "name" => t.name,
        "postedAt" => t.posted_at&.iso8601,
        "settleAmountInCents" => t.settle_amount_in_cents,
        "settleCurrencyCode" => t.settle_currency_code
      }
    end
  end
end