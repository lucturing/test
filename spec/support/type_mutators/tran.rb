module TypeMutators
  class Tran
    def self.present(t)
      {
        'id' => t.id.to_s,
        'account' => { 'id' => t.account.id.to_s },
        'amountInCents' => t.amount_in_cents,
        'occurredAt' => t.occurred_at.iso8601,
        'comments' => [],
        'name' => t.name,
        'description' => t.description,
        'pending' => t.pending,
        'ownership' => 'shared',
        'transfer' => nil,
        'goal' => nil
      }
    end
  end
end
