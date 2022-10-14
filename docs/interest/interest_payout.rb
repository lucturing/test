stop prettier)


accounts = Account.fbo.not_closed.not_pending_closure.interest_eligible.where('created_at <= ?', 1.month.ago.end_of_month).where(tp_locked: false); nil
snap_month = 9
snap_year = 2022

accounts_owed_in_cents = {}
accounts.find_each do |account|
  d = 1.month.ago.beginning_of_month.to_date
  e = 1.month.ago.end_of_month.to_date
  mas = account.monthly_account_snapshots.find_by(month: snap_month, year: snap_year)
  rate = mas.interest_rate
  daily_amounts = []
  while d <= e
    amt =
      BalanceSnapshot.find_by(
        obj: account,
        recorded_at: d.beginning_of_day..d.end_of_day
      )&.eod_source_balance_in_cents || 0

    daily_amounts << (amt * (mas.interest_rate / 365))
    d += 1.day
  end
  accrued = (daily_amounts.sum / 100).round(2).to_f
  accounts_owed_in_cents[account.id] = accrued if accrued != 0.0 && accrued > 0
end; nil

accounts_owed_in_cents.values.sum

internal_adjustments = []
accounts_owed_in_cents.map do |account_id, interest_amount|
  interest_amount_in_cents = (interest_amount * 100).to_i
  account = Account.find(account_id)
  next unless account.eligible_for_adjustment?
  ia = InternalAdjustment.create(
      creator: Admin.system_account,
      from: InternalAccount.fees_account,
      to: account,
      code: 'interest_disbursement',
      amount_in_cents: interest_amount_in_cents,
      source: account,
      idempotency_key: "interest-disbursement-#{account.id}-#{snap_month}-#{snap_year}"
    )
  ia.process
  internal_adjustments << ia
end; nil

internal_adjustments.select { |ia| !ia.completed_processing? }
