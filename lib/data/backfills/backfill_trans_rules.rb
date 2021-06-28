require 'csv'
data = CSV.read("#{Rails.root}/lib/data/backfills/tran_to_rules.csv")

data.map do |line|
  id = line[0]
  applied_rule_ids = line[1].gsub('{', '').gsub('}', '').split(',')
  puts "#{id} - #{applied_rule_ids.inspect}"

  tran = Tran.find(id)
  next unless tran
  rules = tran.account.rules.where(id: applied_rule_ids)
  if tran.update(rules: rules)
    puts "Updated #{id} with #{rules.count} / #{applied_rule_ids.count}"
  end
end
