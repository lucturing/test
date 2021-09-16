received_emails = []
accounts_pending_opt_in =
  Account
    .not_closed
    .miser
    .joins(:users)
    .left_outer_joins(:object_migration_to)
    .where(object_migration_to: { id: nil })
    .group('accounts.id')

users_to_notify =
  User
    .joins(:accounts)
    .left_outer_joins(:fbo_pending_migration)
    .where(accounts: accounts_pending_opt_in)
    .where(fbo_pending_migrations: { completed_at: nil })
    .group('users.id')

users_to_notify.map do |user|
  begin
    FboOptinMailer.last_chance_notice(user: user).deliver
    received_emails << user.email
    puts "Sent - #{user.id} @ #{user.email}"
  rescue Exception
    next
  end
end

puts "Sent to #{received_emails.count} users"
