feature_names = TeamFeature::ENABLED_FOR_JOINT

feature_names.each do |feature_name|
  feature = TeamFeature.find_by(name: feature_name)

  teams_with_feature =
    Team.joins(:features).where(features: { id: feature.id }).distinct

  teams_to_update =
    Team
    .joint
    .with_open_accounts
    .where.not(id: teams_with_feature.select(:id))

  ct = teams_to_update.count
  idx = 0
  teams_to_update.find_each do |team|
    idx += 1
    puts "Updating #{idx} / #{ct}"

    team.feature_accesses
        .create_or_find_by(owner: team)
        .update(activated_at: Time.current)
  end
end
