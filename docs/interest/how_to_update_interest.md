# When the new interest rate goes into effect, you will need to update:

- the two constants in Accounts model for default vs vip.
- Account#default_interest_rate's default value in the db and for every existing account with `Account.where(interest_eligible: true).update_all(default_interest_rate: RATE)`
- MonthlyAccountSnapshot#interest_rate default value in the db
- Any MonthlyAccountSnapshots that are already generated for the month that the new rate goes into affect and the month after.

```
std_rate = 0.0054
vip_rate = 0.0218
ineligible_ids = Account.where(interest_eligible: false).pluck(:id)

[[CURRENT_MONTH,CURRENT_YEAR],[NEXT_MONTH,NEXT_YEAR]].map do |set|
  # Standard Interest
  MonthlyAccountSnapshot.where(
    month: set[0], year: set[1], is_vip: false
  ).where.not(account_id: ineligible_ids).update_all(interest_rate: std_rate)

  # VIP interest
  MonthlyAccountSnapshot.where(
    month: set[0], year: set[1], is_vip: true
  ).where.not(account_id: ineligible_ids).update_all(interest_rate: vip_rate)
end
```

These values is what impacts what the user sees in-app, what gets paid out, and whats included in emails.

# Sending the mailer

After updating and deploying these changes, you can send the mailer. IMPORTANT: Before sending, be sure to verify the subject line % and the % and date in the email copy.

```ruby
AccountOwnership.joins(:account).where(
  account: { status: 'open', close_requested_at: nil, closed_at: nil, interest_eligible: true }
).distinct(:user_id).pluck(:user_id).map do |id|
  Users::InterestChangeNotifierJob.perform_later(
    id: id,
    new_rate: 1.2345, # will be truncated to 2 decimal places
    effective_date: Date.today
  )  
end
```
