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
