# - [ ] Update paycheck streams to have a `latest_amount_in_cents` column
# - [ ] Flip feature flag enabling paycheck streams to on
# - [ ] Migrate recurring item streams automations to paycheck streams
# - [ ] Archive recurring item streams

PaycheckStream.where(
  latest_amount_in_cents: nil
).find_each do |ps|
  PaycheckStreams::Upserter.new(
    incoming_ach_datum: ps
      .incoming_ach_data
      .order(effective_date: :desc)
      .first
  ).process
end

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
        nil,
        'Paycheck stream found and automation updated'
      ]
    end
  else
    incoming_ach_datum = IncomingAchDatum.joins(:tran).find_by(
      tran: ris.trans
    )
    if incoming_ach_datum.present?
      paycheck_stream = incoming_ach_datum.paycheck_stream
      if paycheck_stream.blank?
        [
          automation.id,
          ris.id,
          nil,
          incoming_ach_datum.id,
          nil,
          'No paycheck stream found, but incoming ACH exists'
        ]
      end
    else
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
end

report = CSV.generate(headers: true) do |csv|
  csv << %w[automation_id ris_id paycheck_stream_id incoming_ach_id tx_id notes]
  Automation
    .not_deleted
    .active
    .where(source_type: 'RecurringItemStream')
    .find_each do |automation|
    csv << migrate(automation, dry_run:)
  end
end

puts report
