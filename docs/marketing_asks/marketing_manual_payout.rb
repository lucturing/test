stop prettier)

account_range_start = DateTime.parse('2022-01-26 00:00:00 Pacific Time (US & Canada)')
account_range_end = DateTime.parse('2022-02-01 23:59:59 Pacific Time (US & Canada)')
dd_range_end = Date.parse('2022-02-28 23:59:59 Pacific Time (US & Canada)').end_of_day

# Get all accounts created within the offer time range and select which ones have an owner
# who was on MM first
accounts = Account.where(created_at: account_range_start..account_range_end, closed_at: nil, zeta_locked_at: nil).select do |a|
    primary_user = a.users.first
    partner_user = a.users.last
    primary_user_pfm_start_date = primary_user.pfm_user.env_initialized_on
    partner_user_pfm_start_date = partner_user.pfm_user.env_initialized_on

    if primary_user_pfm_start_date &&
          primary_user_pfm_start_date > primary_user.created_at
      # primary user was in MM first, so converted
      true
    elsif partner_user_pfm_start_date &&
          partner_user_pfm_start_date > partner_user.created_at
      # primary user was in MM first, so converted
      true
    else
      false
    end
  end; nil

have_good_transfers = []
have_bad_transfers = []
have_dd = []

# Of the eligible accounts, find which ones meet the payout terms
eligible_for_payout = accounts.select do |a|
  first_bad_xfer = Transfer.where(account: a, from_type: 'Counterparty').where('created_at <= ?', account_range_end).where(status: ['canceled', 'error', 'hold', 'pending'])
  first_good_xfer = Transfer.where(account: a, from_type: 'Counterparty').where('created_at <= ?', account_range_end).where(status: 'sent')
  first_dd = a.trans.real.credit.where(direct_deposit: true).where('created_at <= ?', dd_range_end).where('amount_in_cents > ?', Tran::MICRODEPOSIT_THRESHOLD).first
  
  if first_bad_xfer.present?
    have_bad_transfers << a.id
  end
  if first_good_xfer.present?
    have_good_transfers << a.id
  end
  if first_dd.present?
    have_dd << a.id
  end
  
  first_good_xfer.present? || first_dd.present?
  end; nil

payouts = []
failed = []
# Payout the eligible accounts
eligible_for_payout.map do |a|
  ia = InternalAdjustment.create(
    creator: Admin.system_account,
    from: InternalAccount.fees_account,
    to: a,
    code: 'marketing_promo',
    amount_in_cents: 2500,
    source: a,
    idempotency_key: "marketing-may-2022-spend-promo-#{a.id}"
  )
  if ia.persisted?
    ia.process
    payouts << ia
  else
    failed << ia
  end
end; nil