users = []
begin
  users =
    User
      .joins(:kyc_data)
      .where(kyc_application_denied_at: nil)
      .where(kyc_data: { outcome: 'Denied' })
end

puts "Backfilling #{users.count} users..."
users.find_each { |user| ::Kyc::DenyList.new(user: user).process }
puts 'DONE!'
