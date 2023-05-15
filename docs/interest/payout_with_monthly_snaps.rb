stopprettier)

# Step 1
# calculate interest for all the snaps needed
# this should already have been run on the 3rd by tasks.rb
#Accounts::InterestCalculatorJob.perform_later

# Step 2
# wait for that to fully finish. it doesnt take too long, check sidekiq.

# Step 3
# Pay interest
Accounts::InterestProcessorJob.perform_later

# Step 4
# Check the numbers - https://zeta.metabaseapp.com/dashboard/4-interest-paid-aggregates
# Share update in #banking


# Running the review request email job

# Running every eligible user

Reviews::SendReviewRequestEmailsJob.perform_later

# Running by individual AppReviewRequest ID

Reviews::SendReviewRequestEmailsJob.perform_later(id: app_review_request.id)
