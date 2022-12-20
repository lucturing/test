# When the new interest rate goes into effect, you will need to update:

- the two constants in Accounts model for default vs vip.
- Account#default_interest_rate's default value in the db and for every existing account with `Account.where(interest_eligible: true).update_all(default_interest_rate: RATE)`
- MonthlyAccountSnapshot#interest_rate default value in the db
- Any MonthlyAccountSnapshots that are already generated for the month that the new rate goes into affect and the month after.

```
MonthlyAccountSnapshot.where(
  month: MONTH, year: YEAR, dd_payroll: true
).where.not(
  account_id: Account.where(interest_eligible: false).pluck(:id)
).update_all(interest_rate: RATE)
```

These values is what impacts what the user sees in-app, what gets paid out, and whats included in emails.

# Sending the mailer

After updating and deploying these changes, you can send the mailer. IMPORTANT: Before sending, be sure to verify the subject line % and the % and date in the email copy.

```ruby
Account
  .fbo
  .not_closed
  .not_pending_closure
  .pluck(:id)
  .map { |id| Accounts::InterestChangeNotifierJob.perform_later(id: id) }
nil
```

# Running the review request email job

# Running every eligible user

```ruby
Reviews::SendReviewRequestEmailsJob.perform_later
```

# Running by individual AppReviewRequest ID

```ruby
Reviews::SendReviewRequestEmailsJob.perform_later(id: app_review_request.id)
```
