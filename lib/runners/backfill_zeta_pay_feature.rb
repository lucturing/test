feature = TeamFeature.find_by(name: TeamFeature::ZETA_PAY)

teams_with_feature = nil
begin
  teams_with_feature =
    Team.joins(:features).where(features: { id: feature.id }).distinct
end

teams_to_update = nil
begin
  teams_to_update =
    Team
      .joins(:accounts)
      .merge(Account.open)
      .where.not(id: teams_with_feature.select(:id))
end

ct = teams_to_update.count
idx = 0
teams_to_update.find_each do |team|
  idx += 1
  puts "Updating #{idx} / #{ct}"
  Features::Flipper.new(owner: team, feature: feature).enable
end
