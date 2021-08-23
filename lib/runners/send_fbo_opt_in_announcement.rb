received_emails = []
Account.not_closed.map do |account|
  account.users.map do |user|
    FboOptInMailer.announcement(user: user).deliver
    received_emails << user.email
    puts "Sent - #{user.id} @ #{user.email}"
  end
end

puts "Sent to #{received_emails.count} users"
