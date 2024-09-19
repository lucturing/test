feature_names = TeamFeature::ENABLED_FOR_JOINT

feature_names.each do |feature_name|
  feature = TeamFeature.find_by(name: feature_name)

  teams_with_feature =
    Team.joins(:features).where(features: { id: feature.id }).distinct

  teams_to_update =
    Team
    .joins(:accounts)
    .merge(Account.open)
    .where.not(id: teams_with_feature.select(:id))

  ct = teams_to_update.count
  idx = 0
  teams_to_update.find_each do |team|
    idx += 1
    puts "Updating #{idx} / #{ct}"
    Features::Flipper.new(owner: team, feature:).enable
  end
end
