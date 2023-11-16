account_id = 15_812
cp_id = 3_443_834

account = Account.find(account_id)
cp = Counterparty.find(cp_id)

unless cp.creator_id.in?(account.user_ids)
  raise Exception.new('that user doesnt belong to this account')
end

# Unlock account at bank level if locked
was_locked = account.tp_data.locked
if was_locked
  puts 'MUST UNLOCK FIRST'
  Accounts::Locker.new(account: account).request_bank_unlock
end

while account.tp_data(force_refresh: true).locked
  puts 'Checking unlock'
  sleep(1)
end

# Create sameday transfer
xfer =
  Transfer.create(
    from: account,
    to: cp,
    creator: Admin.kevin,
    amount_in_cents: account.last_available_balance,
    service: 'sameday',
    context: 'transfer',
    provider: 'ach',
    process_on: Date.today,
    bypass_account_locked: true,
    skip_notifications: true
  )

# Process transfer
if xfer.persisted?
  Transfers::Processor
    .new(transfer: xfer)
    .process(skip_pending_closure_check: true)
end

puts xfer.reload.tp_id
