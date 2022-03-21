stop it prettier)


no_device_tokens = []
sent_to = []

accounts =
  Account.fbo.open.not_pending_closure.where(
    created_at:
      Time.current.beginning_of_year..Date.parse('2022-02-17').end_of_day,
    initially_funded_at: nil
  ).select{|a| !a.attempted_funding?}
  
users = []
accounts.map do |a|
  a.users.map do |u|
    u.push_tokens.present? ? users << u : no_device_tokens << u
  end
end; nil

users.map do |user|
  # throttle ourselves
  sleep(2) if sent_to.count > 0 && sent_to.count % 20 == 0

  begin
    PushNotifications::Creator.new(
      user: user,
      title: 'Start growing that green 🪴💵',
      body:
        "Make a deposit into your account and let Zeta automate your saving & spending",
      event: 'move_money',
      no_rollup: true,
      meta: {
        grouping: 'move_money'
      },
      priority: 'high'
    ).create
    sent_to << user.id
  rescue StandardError
    next
  end
end; nil

users.map { |u| [u.id, u.email] }
