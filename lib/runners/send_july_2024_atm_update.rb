# Send test emails to Brett, Hannah, and myself

test_users = [
  OpenStruct.new(email: 'brett@askzeta.com'),
  OpenStruct.new(email: 'hannah@askzeta.com'),
  OpenStruct.new(email: 'anna@askzeta.com')
]

test_users.each do |user|
  AccountMailer.july_2024_atm_update(user:).deliver_now
end

# Notify all users with open accounts
open_accounts = Account.open.not_pending_closure
notifiable_user_ids = User
                      .joins(:accounts)
                      .where(accounts: { id: open_accounts.ids })
                      .pluck(:id)
                      .uniq

puts "Notifying #{notifiable_user_ids.count} users"

notifiable_user_ids.each do |user_id|
  AccountMailer.july_2024_atm_update(user: User.find(user_id)).deliver_later
end
