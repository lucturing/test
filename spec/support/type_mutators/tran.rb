module TypeMutators
  class Tran
    def self.present(t)
      {
        "id" => t.id.to_s,
        "account" => { "id" => t.account.id.to_s },
        "amountInCents" => t.amount_in_cents,
        "authorizedAt" => t.authorized_at.iso8601,
        "memos" => [],
        "name" => t.name,
        "postedAt" => t.posted_at&.iso8601
      }
    end
  end
end