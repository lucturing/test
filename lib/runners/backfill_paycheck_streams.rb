# For all recurring item streams that
# Have a source that is an active account
# Have a flow of paycheck
# Have a nil archived_at timestamp
# Has the stream been promoted to an Automation that is not deleted?
# Yes → Replace automation source with equivalent paycheck stream.
# No → Archive RIS

def decision_ris(ris)
  if Automation.not_deleted.active.exists?(source: ris)
    return 'MIGRATE_AUTOMATION'
  end
  return 'ARCHIVE' if ris.trans.maximum(:occurred_at).blank?
  return 'ARCHIVE' if ris.trans.maximum(:occurred_at).before?(3.months.ago)
  return 'MIGRATE' if ris.trans.where.not(incoming_ach_datum_id: nil).exists?

  'UNKNOWN'
end
report = CSV.generate(headers: true) do |csv|
  csv << %w[RIS_ID Has_Automation Account_ID Has_Incoming_ACH Merchant_Name
            Last_Occurred First_Occurred Decision]
  # 2815 in production
  RecurringItemStream
    .paycheck_suggestions
    .not_archived
    .where(source: Account.open)
    .includes(:trans)
    .find_each do |ris|
    csv << [
      ris.id,
      Automation.exists?(source: ris),
      ris.source_id,
      ris.trans.where.not(incoming_ach_datum_id: nil).exists?,
      ris.merchant_name.squish,
      ris.trans.maximum(:occurred_at)&.to_date&.iso8601,
      ris.trans.minimum(:occurred_at)&.to_date&.iso8601,
      decision_ris(ris)
    ]
  end
end

puts report
