desc 'Kicks off the FBO account creation process for a miser account'
task create_fbo_account_from_miser: :environment do
  puts "Enter account ID(s): \n(leave blank to create accounts for all unmigrated accounts w/completed opt-in)"
  account_ids = STDIN.gets.chomp.split(',').map { |n| Integer(n) }

  pending_migrations =
    FboPendingMigration
      .joins(:account)
      .where.not(ssn_last_4: nil)
      .where.not(ssn_token: nil)
      .left_outer_joins(account: :migrated_to)
      .where(accounts: { object_migrations: { to_id: nil } })

  accounts =
    if account_ids.any?
      pending_migrations.where(account_id: account_ids)
    else
      pending_migrations
    end
  # wip
end
