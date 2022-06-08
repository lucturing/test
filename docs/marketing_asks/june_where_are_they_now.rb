account_ids = %w[3146 3502 3739 3216 3415 1923 3266 2563 1977]

accounts = Account.where(id: account_ids)

results =
  accounts.map do |a|
    [
      a.id,
      a.users.first.email,
      a.users.last.email,
      a.last_current_balance.to_f / 100,
      a
        .trans
        .where(
          created_at: 1.month.ago.beginning_of_month..1.month.ago.end_of_month
        )
        .where.not(card_id: nil)
        .sum(:amount_in_cents)
        .to_f / 100
    ]
  end
