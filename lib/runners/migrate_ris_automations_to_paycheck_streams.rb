dry_run = true
def migrate(automation, dry_run: true)
  ris = automation.source
  paycheck_stream = PaycheckStream.joins(:trans).find_by(
    trans: { recurring_item_stream_id: ris.id }
  )
  ris.archive! unless dry_run
  if paycheck_stream.present?
    if paycheck_stream.automations.active.not_deleted.exists?
      [
        automation.id,
        ris.id,
        paycheck_stream.id,
        nil,
        'Paycheck stream already has an active automation'
      ]
    else
      automation.update(source: paycheck_stream) unless dry_run
      [
        automation.id,
        ris.id,
        paycheck_stream.id,
        nil,
        'Paycheck stream found and automation updated'
      ]
    end
  else
    puts "No paycheck stream found for automation #{automation.id}, using transaction instead."
    tx = ris.trans.order(occurred_at: :desc).first
    automation.update(source: tx) unless dry_run
    [
      automation.id,
      ris.id,
      nil,
      tx.id,
      'No paycheck stream found, using transaction instead'
    ]

  end
end

report = CSV.generate(headers: true) do |csv|
  csv << %w[automation_id ris_id paycheck_stream_id tx_id notes]
  Automation
    .not_deleted
    .active
    .where(source_type: 'RecurringItemStream')
    .find_each do |automation|
    csv << migrate(automation, dry_run:)
  end
end

puts report
