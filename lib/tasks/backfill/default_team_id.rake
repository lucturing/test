namespace :backfill do
  desc 'Adds default team ID into the user preferences JSONB column'
  task default_team_id: :environment do
    User.includes(:teams).find_each do |user|
      next unless user.pfm_user.present?

      new_preferences =
        if user.preferences.is_a?(String)
          JSON.parse(user.preferences)
        else
          user.preferences || {}
        end

      user.update!(
        preferences:
          new_preferences.merge(defaultTeamId: user.default_team_id).to_json
      )
    rescue StandardError => err
      puts "Encountered error for user ##{user.id}: #{err}"
    end
  end
end
