automation = Automation.find 66
rule = automation.automation_rules.first

suggestions =
  ::Automations::Suggestor.new(
    account: automation.account,
    frequency: automation.frequency,
    excluded_automation_ids: [automation.id]
  ).suggestions

suggestions.each do |suggestion|
  next unless suggestion.to.is_a?(BillReserve)
  d = rule.automation_disbursements.find_by(target: suggestion.to)

  puts "Update disbursement #{d.target.nickname} (#{d.amount_in_cents}) to #{suggestion.total_needed_in_cents}"
  d.update(amount_in_cents: suggestion.total_needed_in_cents)
end
