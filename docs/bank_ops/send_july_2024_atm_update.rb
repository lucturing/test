# Send tests for approval prior to enqueueing the job
test_users = [
  OpenStruct.new(email: 'brett@askzeta.com', first_name: 'Brett'),
  OpenStruct.new(email: 'hannah@askzeta.com', first_name: 'Hannah'),
  OpenStruct.new(email: 'anna@askzeta.com', first_name: 'Anna'),
  OpenStruct.new(email: 'aditi@askzeta.com', first_name: 'Aditi')
]

test_users.each do |user|
  AccountMailer.july_2024_atm_update(user:).deliver_now
end

# Enqueues a job for each open account holder
Mailers::SendJuly2024AtmUpdateToOpenAccountHoldersJob.perform_now
