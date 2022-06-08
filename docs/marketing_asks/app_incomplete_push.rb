stopprettier)

users = []
no_device_tokens = []
User.where('created_at >= ?', Date.parse('2022-05-01').beginning_of_month).map do |u|
  next if u.account_applications.present?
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
        "You're just steps away from your shiny new Zeta joint account - build specifically for couples.",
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

