if !UserFeature.exists?(name: 'personal_account')
  UserFeature.create!(
    name: 'personal_account',
    description:
      'Allows a user to open an individual account via self-serve in the Zeta App'
  )
end

feature = UserFeature.find_by(name: 'personal_account')
user_ids = nil
begin
  user_ids =
    User
      .joins(:waitlists)
      .where(waitlists: { id: 4 })
      .left_joins(:user_feature_accesses)
      .where(user_feature_accesses: { activated_at: nil })
      .pluck(:id)
end

begin
  results =
    user_ids.map do |id|
      user = User.find(id)
      feature.enable_for(owner: user)
      "#{id},#{feature.enabled_for?(owner: user) ? 'Success' : 'Failure'}"
    rescue StandardError => e
      "#{id},#{e}"
    end

  puts 'User ID,Result'
  puts results.join("\n")
end
