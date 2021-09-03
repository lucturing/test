Account
  .miser
  .not_closed
  .not_pending_closure
  .map do |account|
    unless account.team
      puts "Account #{account.id} does not have a team"
      next
    end
    next unless account.migrated_to
    next if account.team.feature_limited?

    account.enable_for_migrating
  end
