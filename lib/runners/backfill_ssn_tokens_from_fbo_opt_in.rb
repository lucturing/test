results =
  Profile
    .joins(user: :fbo_pending_migration)
    .where(ssn_token: nil)
    .where.not(fbo_pending_migration: { ssn_token: nil })
    .each_with_object({ failed: [], succeeded: [] }) do |profile, memo|
      migration = profile.user.fbo_pending_migration
      if profile.update(ssn_token: migration.ssn_token)
        memo[:succeeded] << profile.user_id
      else
        memo[:failed] << profile.user_id
      end
    end
    .each do |result, ids|
      puts "#{result} (#{ids.count}):"
      puts ids.join(', ')
    end
