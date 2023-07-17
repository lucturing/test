# Load all VIP teams that are waitlisted for automation plus
teams = nil
begin
  teams =
    Team
      .with_vip_accounts
      .joins(:waitlists)
      .where(waitlists: { name: 'automation_plus' })
      .where.not(
        id:
          FeatureAccess
            .enabled
            .where(feature: TeamFeature.where(name: 'paycheck_automation'))
            .select(:owner_id)
      )
end

team_feature = ::TeamFeature.find_by(name: 'paycheck_automation')

# Enable automation plus for each that has a paycheck suggestion
teams.each do |team|
  if team.accounts.any? do |a|
       a.recurring_item_streams.active.paycheck_suggestions.exists?
     end
    Features::Flipper.new(owner: team, feature: team_feature).enable
  end
end
