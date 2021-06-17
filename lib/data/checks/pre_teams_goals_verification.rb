data = {}

Account.all.find_each do |account|
  goals = account.goals

  data["account-#{account.id}"] =
    goals.map { |goal| [goal.id, goal.balance_in_cents] }
end

File.open(
  "#{Rails.root}/lib/data/checks/pre-teams-goals-verification.json",
  'w'
) { |f| f.write data.to_json }
