data =
  JSON.parse(
    File.read("#{Rails.root}/lib/data/checks/pre-teams-goals-verification.json")
  )

failing = []
missing = []
data.map do |k, goal_data|
  id = k.gsub('account-', '').to_i
  account = Account.find_by(id: id)
  unless account
    raise Exception.new("Account #{id} could not be found. stopping.")
  end
  puts "Checking #{id} - Verifying #{goal_data.count} goals"
  goal_data.map do |datum|
    goal_id, balance_in_cents = datum

    goal = account.goals.find_by(id: goal_id)
    unless goal
      missing << goal_id
      next
    end
    failing << goal_id unless goal.balance_in_cents == balance_in_cents
  end
end

puts "Balance check fails: #{failing.count} goals. #{failing.inspect}"
puts "Missing goal fails: #{missing.count} goals. #{missing.inspect}"

puts "We're in luck. Good job Anna" if failing.empty? && missing.empty?
