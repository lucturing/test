users = User.joins(:accounts).merge(Account.individual).distinct
total = users.count

users.find_each { |user| Users::GenerateDefaultZetaTag.new(user: user).process }

puts "Backfilled #{total} users"
