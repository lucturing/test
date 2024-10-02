# Find paycheck streams that have incoming ACH records
# with varying company names but the same company external ID + name

DRY_RUN = true

# For all incoming ACHes with a different company name
# but the same company external ID and name
# Spin up a new PaycheckStream with the same company external ID and name
# and the new company name
# and associate all matching incoming ACHes with the new PaycheckStream
def handle_stream(stream, dry_run: false, csv: nil)
  incoming_ach_data = stream.incoming_ach_data
  company_name = stream.company_name

  incoming_ach_data.group_by(&:company_name).each do |name, iads|
    next if name == company_name

    upserter = PaycheckStreams::Upserter.new(
      incoming_ach_datum: iads.order(effective_date: :desc).first
    )
    if dry_run
      csv << [stream.id, company_name, name,
              upserter.paycheck_detector.detected?, iads.count,
              iads.maximum(:effective_date)]
    else
      upserter.process
      new_stream = upserter.stream
      if new_stream&.persisted?
        iads.update_all(paycheck_stream_id: new_stream.id)
      end
    end
  end
end

def prod_handle_stream(stream, csv: nil)
  incoming_ach_data = stream.incoming_ach_data
  company_name = stream.company_name

  incoming_ach_data.group_by(&:company_name).each do |name, iads|
    csv << [stream.id, company_name, name, nil, iads.count,
            iads.maximum(:effective_date).to_fs('YYYY/MM/DD')]
  end
end

streams = PaycheckStream.joins(:incoming_ach_data)
                        .group('paycheck_streams.id')
                        .having('COUNT(DISTINCT incoming_ach_data.company_name) > 1')

CSV.generate(headers: true) do |csv|
  csv << %w[existing_paycheck_stream_id company_name new_company_name
            new_stream_detected
            incoming_ach_count last_occurrence_at]
  streams.each do |stream|
    prod_handle_stream(stream, csv:)
  end
end
