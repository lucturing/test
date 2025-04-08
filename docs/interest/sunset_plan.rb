# on 4/9/2025

# Turn off SAM
# deploy changes to return error from createUser and submitAccountApplication
# trigger shutdown email
Users::ShutdownSendJob.perform_later

# after 5p ET on 4/9/2025
# Trigger interest calc for april 1-9
Accounts::InterestCalculatorJob.perform_later(month: 4, year: 2025)
# Deploy change to account.rb to set interest to 0%
# update all may 2025 interest rates to 0%
MonthlyAccountSnapshot.where(
  month: 5, year: 2025, is_vip: true
).where.not(
  account_id: Account.where(interest_eligible: false).pluck(:id)
).update_all(
  interest_rate: 0, updated_at: Time.current
)
