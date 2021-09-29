def ugh
  post_settings_migration_statuses = %w[
    settings_started
    settings_completed
    funding_started
    funding_completed
    partner_funding_started
    partner_funding_completed
    move_money_started
    move_money_completed
    completed
    partner_completed
  ]

  Account
    .not_closed
    .fbo
    .find_each do |account|
      # Only do this for accounts that have completed migration
      old_account = account.migrated_from
      if old_account.present? &&
           old_account
             .fbo_pending_migrations
             .pluck(:status)
             .any? { |s| post_settings_migration_statuses.include?(s) }
        # this is idempotent
        FboMigration::Migrators::Rules.new(from_account: old_account).process
      end
    end
end
