# In order to increase the number of users who purchase Automation+, we will

# turn off the Smart Reserve feature flag for teams that have NEVER funded.

feature = TeamFeature.find_by(name: TeamFeature::SMART_BILLS)

affected_team_ids = []

# Remove feature listing for closed accounts
Account.closed.find_each do |account|
  feature.disable_for(owner: account.team)
  affected_team_ids << account.team.id
end

# Remove from teams that have smart bills enabled but have no active smart bills
teams = nil
begin
  teams =
    Team
      .joins(:enabled_features)
      .where(features: { id: feature.id })
      .left_joins(accounts: :bills)
      .having("COUNT(bills.id) FILTER (WHERE bills.reserve_mode = 'smart') = 0")
      .group('teams.id')
      .distinct
end

teams.find_each do |team|
  feature.disable_for(owner: team)
  affected_team_ids << team.id
end

puts "Removed Smart Reserve feature from #{affected_team_ids.count} teams"
puts "Affected team ids: \n#{affected_team_ids.join("\n")}"
