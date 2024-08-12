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

accounts = Account.open.joins(:incoming_ach_data)
                  .where(incoming_ach_data: { direction: 'credit' })
                  .distinct

accounts.each.with_index do |account, i|
  puts "---- #{i + 1} of #{accounts.count} ----"

  account
    .incoming_ach_data
    .where(direction: 'credit')
    .group(:company_external_id)
    .count.keys.compact.each do |ext_id|
    iad = account
          .incoming_ach_data.where(company_external_id: ext_id)
          .order(effective_date: :desc)
          .first
    detector = IncomingAches::PaycheckDetector.new(incoming_ach_datum: iad)
    if detector.detected?
      puts "Paycheck detected for #{iad.id}"
      PaycheckStreams::Upserter.new(
        incoming_ach_datum: iad
      ).process
    else
      puts "No paycheck detected for #{iad.id}"
    end
  end
end

report = CSV.generate(headers: true) do |csv|
  csv << %w[account_id name company_desc count]
  account_ids.each do |account_id|
    account = Account.find(account_id)
    if account.reload.paycheck_streams.exists?
      account.reload.paycheck_streams.each do |paycheck_stream|
        csv << [account_id, paycheck_stream.name,
                paycheck_stream.company_desc, paycheck_stream.incoming_ach_data.count]
      end
    else
      csv << [account_id, nil, nil, nil]
    end
  end
end

puts report

# Find existing paycheck streams that correlate to Automations with a source of RIS
report = CSV.generate(headers: true) do |csv|
  csv << %w[link automation_id automation_name RIS_ID paycheck_stream_id
            paycheck_stream_name]

  # 130 in production
  Automation
    .not_deleted
    .active
    .where(source_type: 'RecurringItemStream')
    .find_each do |automation|
      ris = automation.source
      paycheck_stream = PaycheckStream.joins(:trans).find_by(
        trans: { recurring_item_stream_id: ris.id }
      )
      csv << if paycheck_stream.present?
               [
                 "https://jarvis.askzeta.com/users/automation?id=#{
                  automation.account_id
                }&automationId=#{
                  automation.id
                }&userId=#{
                  automation.account.user_ids.first
                }",
                 automation.id,
                 automation.name,
                 ris.id,
                 paycheck_stream.id,
                 paycheck_stream.company_name
               ]
             else
               [
                 "https://jarvis.askzeta.com/users/automation?id=#{
                  automation.account_id
                }&automationId=#{
                  automation.id
                }&userId=#{
                  automation.account.user_ids.first
                }",
                 automation.id,
                 automation.name,
                 ris.id,
                 nil,
                 nil
               ]
             end
    end
end

puts report
