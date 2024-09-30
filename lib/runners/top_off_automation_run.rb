include ApplicationHelper
automation_instance_id = '5095'
automation_instance = AutomationInstance.find_by_id(automation_instance_id)

new_amounts = automation_instance.automation_disbursements.map do |disbursement|
  transferred_amount = disbursement.realized_amount_in_cents || 0
  needed_amount = disbursement.lunchlady_estimated_amount_in_cents - transferred_amount
  next unless needed_amount.positive?

  {
    name: disbursement.name,
    to_id: disbursement.target_id,
    to_type: disbursement.target_type,
    amount_in_cents: needed_amount
  }
end.compact

total = new_amounts.sum { |disbursement| disbursement[:amount_in_cents] }

puts <<~MESSAGE
  Catch up transfer amount: $#{cents_to_dollars(total)}
  Disbursements:
  #{new_amounts.map { |disbursement| "  #{disbursement[:name]} - $#{cents_to_dollars(disbursement[:amount_in_cents])}" }.join("\n")}
MESSAGE

transfer = Transfer.create(
  from: automation_instance.account,
  to: automation_instance.account,
  amount_in_cents: total,
  process_on: Date.today,
  notes: "Manual catch up transfer for automation instance processed #{automation_instance.processed_at.to_fs(:month_day_and_year)}",
  creator: automation_instance.automation.creator,
  service: Transfer::ON_DEMAND_SERVICE,
  process_now: true
)
transfer.disbursements.create(
  creator: automation_instance.automation.creator,
  effects: new_amounts.map do |d|
             d.except(:name)
           end
)

processor = Transfers::Processor.new(transfer:)
processor.process
