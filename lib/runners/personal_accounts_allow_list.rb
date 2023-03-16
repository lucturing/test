feature = UserFeature.find_by(name: 'personal_account')
users = nil

begin
  users =
    User
      .includes(:accounts)
      .joins(:accounts)
      .where(accounts: Account.not_demo.open)
      .distinct
end

begin
  results =
    users.map do |user|
      if user.accounts.where(demo: true).zero?
        feature.enable_for(owner: user)
        "#{user.id},#{feature.enabled_for?(owner: user) ? 'Success' : 'Failure'},"
      else
        "#{user.id},Failure,Has demo account(s)"
      end
    rescue StandardError => e
      "#{user.id},Failure,#{e}"
    end

  puts 'User ID,Result,Reason'
  puts results.join("\n")
end

# Below: Querying users to roll over from waitlist to feature-enabled
# begin
#   users =
#     User
#       .joins(:waitlists)
#       .where(waitlists: { id: 4 })
#       .left_joins(:feature_accesses)
#       .where(feature_accesses: { activated_at: nil })
# end
