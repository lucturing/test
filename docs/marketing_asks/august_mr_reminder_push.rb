stopprettier)

users = []
no_device_tokens = []
User.where(created_at: Date.parse('2022-07-12').beginning_of_day..Date.parse('2022-08-14').end_of_day).map do |u|
  next unless u.account_applications.last&.status == 'manual_review'
  next if u.accounts.present? # just in case
  u.push_tokens.present? ? users << u : no_device_tokens << u
end; nil


sent_to = []  
users.map do |user| 
  # throttle ourselves
  sleep(2) if sent_to.count > 0 && sent_to.count % 20 == 0
  begin
    PushNotifications::Creator.new(
      user: user,
      title: "🚨 Action Required: Account Status Pending",
      body:
        "Your application is being reviewed. Tap for next steps.",
      event: 'other',
      no_rollup: true,
      meta: {
        grouping: 'overview'
      },
      priority: 'high'
    ).create
    sent_to << user.id
  rescue StandardError
    next
  end
end; nil

puts "User Count: #{users.count + no_device_tokens.count}"
puts "Eligible for push count: #{users.count}"
puts "Sent to: #{users.count}"
puts "Done"