# Step 1

# Update exclusion list https://docs.google.com/spreadsheets/d/14kD3ozRWB8p0yY6ewvZLvUFGCAPgOU46RDIILwuCx5E/edit#gid=985443384
# with updated user ids to NOT process account closures for. At this point, we're only removing
# user accounts from the list, not adding new ones.
# Read through any comments in the sheet to find ones that need their exclusion removed, and remove them from the exclusion list

# Exclusion list
# to update, modify FboMigration::UserStatus::EXCLUDED_USER_IDS

# To run sync (recommended)
# accounts = FboMigration::MiserCloseout.closure_ready_accounts

# accounts.map do |a|

# note, use process, not mark_closed b/c this handles the exclusion list check
# FboMigration::MiserCloseout.new(account: a).process
# end

# To run async (not recommended)
# FboMigration::MiserCloseout.enqueue_eligible_accounts

# At this point, were talking a few dozen accounts needing closure, not the original batch of ~300
# so i recommend running synchronously so you can investigate any issues. Be wary of the other methods
# in the MiserCloseout class - they can be dangerous.
# accounts.map { |a| FboMigration::MiserCloseout.new(account: a).process }
