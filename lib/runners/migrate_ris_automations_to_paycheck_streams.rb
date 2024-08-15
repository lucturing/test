def migrate(automation)
  ris = automation.source
  paycheck_stream = PaycheckStream.joins(:trans).find_by(
    trans: { recurring_item_stream_id: ris.id }
  )
  if paycheck_stream.present?
    if paycheck_stream.automations.active.not_deleted.exists?
      puts "Paycheck stream #{paycheck_stream.id} already has an active automation, skipping."
    else
      automation.update(source: paycheck_stream)
    end
  else
    puts "No paycheck stream found for automation #{automation.id}, using transaction instead."
    automation.update(source: ris.trans.order(occurred_at: :desc).first)
  end
  ris.archive!
end

Automation
  .not_deleted
  .active
  .where(source_type: 'RecurringItemStream')
  .find_each do |automation|
  migrate(automation)
end
