# set this to when marketing wants the reporting to start
baseline = Time.current.beginning_of_month

# These are the data points
funded_ct =
  BalanceSnapshot
    .where(recorded_at: baseline, obj_type: 'Account')
    .where('current_balance > 0')
    .count
accounts_with_dd =
  Tran
    .where(occurred_at: baseline - 31.days..baseline)
    .where(direct_deposit: true)
    .distinct(:account_id)
    .pluck(:account_id)
accounts_with_rt =
  Transfer
    .where(process_on: baseline - 31.days..baseline)
    .where(from_type: 'Counterparty')
    .where.not(recurring_transfer_id: nil)
    .distinct(:account_id)
    .pluck(:account_id)

# these are the numbers marketing wants
funded_ct
accounts_with_dd.count
rt_only = (accounts_with_rt - accounts_with_dd).count
dd_only = (accounts_with_dd - accounts_with_rt).count
accounts_with_dd.count
accounts_with_rt.count
