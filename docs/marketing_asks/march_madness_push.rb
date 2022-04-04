stopprettier)

account_ids = BalanceSnapshot.where(
  obj_type: 'Account',
  created_at: 30.days.ago..Time.current
).where(
  'available_balance > ?', 1000
).distinct(:obj_id).pluck(:obj_id)

accounts = Account.fbo.not_pending_closure.not_closed.where(id: account_ids); nil

no_device_tokens = []
sent_to = []  
users = []
accounts.map do |a|
  a.users.map do |u|
    u.push_tokens.present? ? users << u : no_device_tokens << u
  end
end; nil

users.map do |user| 
  # throttle ourselves
  sleep(2) if sent_to.count > 0 && sent_to.count % 20 == 0
  puts "Progress: #{sent_to.count} of #{users.count}"
  begin
    PushNotifications::Creator.new(
      user: user,
      title: "Who's in your final four? 🏀 💚",
      body:
        "Invite the favorite teams in your life to Zeta, and until 4/4, you'll both earn double referral bonuses.",
      event: 'referral',
      no_rollup: true,
      meta: {
        grouping: 'referral'
      },
      priority: 'high'
    ).create
    sent_to << user.id
  rescue StandardError
    next
  end
end; nil

users.map { |u| [u.id, u.email] }

