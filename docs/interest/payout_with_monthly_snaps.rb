stopprettier)

# Step 1
# calculate interest for all the snaps needed
Accounts::InterestCalculatorJob.perform_later

# Step 2
# wait for that to fully finish. it doesnt take too long, check sidekiq.

# Step 3
# Pay interest
MonthlyAccountSnapshot.where(month: 1.month.ago.month, year: 1.month.ago.year, interest_processed_at: nil).find_each do |mas|
  Accounts::InterestProcessor.new(snapshot: mas).process
end; nil

# Step 4
# Check the numbers
# output something in #banking like this:

# September Interest is Paid.
# Stats:
# 1167 accounts paid interest
# 4,838 accounts not paid interest
# of those not paid:
# 4692 earned $0
# 100 are closed
# 44 are locked
# 2 are ineligible for interest
# of those paid:
# 356 were on VIP tier
# 811 were on standard tier
# $2857.48 was paid ($2649.83 to VIP, $207.65 to STD)




# Helpful Queries:
# select subcode, count(id) from internal_adjustments where subcode is not null group by subcode;

# select sum(interest_amount_in_cents) from monthly_account_snapshots where month = 9 and year = 2022 and interest_payment_status = 'sent' and dd_payroll in (null, false);
# select sum(interest_amount_in_cents) from monthly_account_snapshots where month = 9 and year = 2022 and interest_payment_status = 'sent' and dd_payroll = true;

# select interest_payment_errors, count(id) from monthly_account_snapshots where month = 9 and year = 2022 and interest_payment_status = 'error' group by interest_payment_errors;
