# In order to increase the number of users who purchase Automation+, we will
# turn off the Smart Reserve feature flag for teams that have NEVER funded.

feature = TeamFeature.find_by(name: TeamFeature::SMART_BILLS)

affected_team_ids = []

# Remove feature listing for closed accounts
Account.closed.find_each do |account|
  next unless account&.team&.enabled_features&.include?(feature)
  next if affected_team_ids.include?(account.team.id)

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

# Remove from teams that have smart bills enabled but have never funded their account
unfunded_teams_with_smart_bills = nil

begin
  unfunded_teams_with_smart_bills =
    Team
      .joins(:enabled_features, { accounts: :bills })
      .where(features: { id: feature.id })
      .where(accounts: { initially_funded_at: nil, last_current_balance: 0 })
      .having("COUNT(bills.id) FILTER (WHERE bills.reserve_mode = 'smart') > 0")
      .group('teams.id')
end

unfunded_teams_with_smart_bills.find_each do |team|
  return if affected_team_ids.include?(team.id)

  # converts all smart bills to manual
  team.accounts.each do |account|
    account.bills.smart.each { |bill| bill.update(reserve_mode: 'manual') }
  end

  feature.disable_for(owner: team)
  affected_team_ids << team.id
end


puts "Removed Smart Reserve feature from #{affected_team_ids.count} teams"
puts "Affected team ids: \n#{affected_team_ids.join("\n")}"
