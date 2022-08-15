ids =
  Tran
    .where(occurred_at: Time.current.beginning_of_month..Time.current)
    .direct_deposit
    .distinct(:account_id)
    .pluck(:account_id)
accounts = Account.open.where(id: ids)
nil
accounts.map do |a|
  last_dd =
    a
      .trans
      .where(created_at: Time.current.beginning_of_month..Time.current)
      .direct_deposit
      .last
  mgr =
    Tiers::Manager.new(
      tier: 'direct_deposit',
      obj: a,
      opts: {
        tran_id: last_dd.id
      }
    )
  mgr.process
end
nil
