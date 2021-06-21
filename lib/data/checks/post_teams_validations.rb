users_missing_teams = []
User.find_each do |user|
  missing_teams << user.id if user.teams.empty? && user.accounts.present?
end

puts "Users Missing Teams (#{users_missing_teams.count}): #{
       users_missing_teams.inspect
     }"

accounts_missing_teams = []
Account.find_each do |account|
  accounts_missing_teams << account.id if account.team.nil?
end

puts "Accounts Missing teams (#{accounts_missing_teams.count}): #{
       accounts_missing_teams.inspect
     }"
