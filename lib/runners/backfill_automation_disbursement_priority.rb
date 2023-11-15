def priority_for_category(c)
  case c
  when AutomationDisbursement::BILL
    1
  when AutomationDisbursement::GOAL
    2
  when AutomationDisbursement::OTHER_ACCOUNT
    3
  else
    4
  end
end

count = AutomationRule.not_deleted.active.count
idx = 1
AutomationRule
  .not_deleted
  .active
  .pluck(:id)
  .each do |id|
    puts "#{idx} of #{count} (##{id})"
    rule = AutomationRule.includes(:automation_disbursements).find(id)
    rule
      .automation_disbursements
      .sort_by do |a|
        [
          a.priority,
          priority_for_category(a.disbursement_category),
          if a.target.is_a?(Account)
            "an external account (***#{a.target.mask})"
          else
            a.target.name
          end
        ]
      end
      .each_with_index { |a, i| a.update(priority: i + 1) }
    idx += 1
  end

count = AutomationInstance.not_canceled.count
idx = 1
AutomationInstance
  .not_canceled
  .pluck(:id)
  .each do |id|
    puts "#{idx} of #{count} (##{id})"
    instance = AutomationInstance.find(id)
    instance
      .automation_disbursements
      .sort_by do |a|
        [
          a.priority,
          priority_for_category(a.disbursement_category),
          a.target.name
        ]
      end
      .each_with_index { |a, i| a.update(priority: i + 1) }
    idx += 1
  end
