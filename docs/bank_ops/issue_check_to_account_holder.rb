#account_id = 2800
user_id = 1655
user = User.find(user_id)

a = user.accounts.last
was_locked = a.tp_data.locked
# Check recipient permissions
raise Exception.new('that user doesnt belong to this account') unless user

# Unlock account at bank level if locked
if was_locked
  puts 'MUST UNLOCK FIRST'
  Accounts::Locker.new(account: a).request_bank_unlock
end

while a.tp_data(force_refresh: true).locked
  puts 'Checking unlock'
  sleep(1)
end

# create counterparty for mail a check recipient from mailing address
creator =
  Counterparties::ManualCreator.new(
    user: user,
    params: {
      payment_method: 'check',
      name: user.name,
      context: 'paysomeone',
      account_address: {
        street_line_1: user.profile.mailing_street_address_1,
        street_line_2: user.profile.mailing_street_address_2,
        city: user.profile.mailing_city,
        state: user.profile.mailing_state,
        postal_code: user.profile.mailing_zipcode
      }
    }
  )
creator.process
cp = creator.counterparty

unless cp&.persisted?
  raise Exception.new(
          "Check counterparty could not be created: #{creator.errors.full_messages}"
        )
end

# Create on-demand transfer
xfer =
  Transfer.create(
    from: a,
    to: cp,
    creator: Admin.kevin,
    amount_in_cents: a.last_available_balance,
    service: 'on-demand',
    context: 'paysomeone',
    provider: 'check_issue',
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

### YOU NEED TO WAIT A FEW HERE FOR THE TRANFER TO PROCESS AND BALANCE TO UPDATE
while a.tp_data(force_refresh: true).available_balance != '0.00'
  puts 'Checking balance'
  sleep(1)
end

# Relock the account if it was locked
if was_locked
  Accounts::Locker
    .new(account: a)
    .request_bank_lock(reason: 'identity_of_customer_being_investigated')
end

while !a.tp_data(force_refresh: true).locked
  puts 'Checking balance
  '
  sleep(1)
end
