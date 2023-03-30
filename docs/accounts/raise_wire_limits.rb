# Raise an account's wire limit
ID = '???'
YOUR_EMAIL = '???@askzeta.com'
NEW_UPPER_LIMIT = 30_000_00 #$30K

account = Account.find(ID)
admin = Admin.find_by(email: YOUR_EMAIL) || Admin.system_account

begin
  wire_limits =
    account
      .limit_restrictions
      .where(limit_type: 'wire')
      .where('amount_in_cents < ?', NEW_UPPER_LIMIT)

  wire_limits.each do |limit|
    Limits::RestrictionUpdater.new(
      limit_restriction: limit,
      amount_in_cents: NEW_UPPER_LIMIT,
      notes: "Account limit restriction manually updated to #{NEW_UPPER_LIMIT}",
      creator: admin,
      process_on: Date.current
    ).process
  end
end

# ---

# Raise an account's ACH limits
ID = 11_178
YOUR_EMAIL = 'anna@askzeta.com'
NEW_DAILY = 20_000_00 #$20K
NEW_WEEKLY = 50_000_00 #$50K
NEW_MONTHLY = 100_000_00 #$100K

account = Account.find(ID)
admin = Admin.find_by(email: YOUR_EMAIL) || Admin.system_account
limit_types = %w[ach_credit ach_debit]

begin
  daily_limits =
    account
      .limit_restrictions
      .where(limit_type: limit_types)
      .where(period: 'day')
      .where('amount_in_cents < ?', NEW_DAILY)

  daily_limits.each do |limit|
    Limits::RestrictionUpdater.new(
      limit_restriction: limit,
      amount_in_cents: NEW_DAILY,
      notes: "Account limit restriction manually updated to #{NEW_DAILY}",
      creator: admin,
      process_on: Date.current
    ).process
  end

  weekly_limits =
    account
      .limit_restrictions
      .where(limit_type: limit_types)
      .where(period: 'week')
      .where('amount_in_cents < ?', NEW_WEEKLY)

  weekly_limits.each do |limit|
    Limits::RestrictionUpdater.new(
      limit_restriction: limit,
      amount_in_cents: NEW_WEEKLY,
      notes: "Account limit restriction manually updated to #{NEW_WEEKLY}",
      creator: admin,
      process_on: Date.current
    ).process
  end

  monthly_limits =
    account
      .limit_restrictions
      .where(limit_type: limit_types)
      .where(period: 'month')
      .where('amount_in_cents < ?', NEW_MONTHLY)

  monthly_limits.each do |limit|
    Limits::RestrictionUpdater.new(
      limit_restriction: limit,
      amount_in_cents: NEW_MONTHLY,
      notes: "Account limit restriction manually updated to #{NEW_MONTHLY}",
      creator: admin,
      process_on: Date.current
    ).process
  end
end
