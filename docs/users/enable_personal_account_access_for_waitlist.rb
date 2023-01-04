users = nil
feature = UserFeature.find_by(name: 'personal_account')
begin
  users =
    User
      .left_joins(:waitlists, :enabled_user_features)
      .where(waitlists: { name: 'personal_account' })
      .where.not(id: feature.enabled_users.select(:id))
end
users.each { |u| feature.enable_for(user: u) }
