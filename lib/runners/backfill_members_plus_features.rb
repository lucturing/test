def backfill_feature(feature_name, joint_only: false)
  feature = TeamFeature.find_by(name: feature_name)

  teams_with_feature =
    Team.joins(:features).where(features: { id: feature.id }).distinct

  base_teams = joint_only ? Team.joint : Team.all

  teams_to_update =
    base_teams
    .with_open_accounts
    .where.not(id: teams_with_feature.select(:id))

  ct = teams_to_update.count
  idx = 0
  teams_to_update.find_each do |team|
    idx += 1
    puts "Updating #{idx} / #{ct}"

    feature.feature_accesses
           .create_or_find_by(owner: team)
           .update_columns(
             updated_at: Time.current,
             activated_at: Time.current
           )
  end
end

backfill_feature(TeamFeature::COMPANIONS)
backfill_feature(TeamFeature::ADDITIONAL_OWNERS, joint_only: true)
