stopprettier)

apps = []
users = []
no_device_tokens = []
AccountApplication.where('created_at >= ?', Date.parse('2022-05-01').beginning_of_month).where(status: 'manual_review').map do |aa|
  apps << aa
  aa.users.map do |u|
    next if u.accounts.present?
    u.push_tokens.present? ? users << u : no_device_tokens << u
  end
end;nil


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

sent_to.count

