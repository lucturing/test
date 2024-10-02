# Find paycheck streams that have incoming ACH records
# with varying company names but the same company external ID + name

# For all incoming ACHes with a different company name
# but the same company external ID and name
# Spin up a new PaycheckStream with the same company external ID and name
# and the new company name
# and associate all matching incoming ACHes with the new PaycheckStream
def handle_stream(stream, dry_run: true, csv: nil)
  incoming_ach_data = stream.incoming_ach_data
  company_name = stream.company_name

  incoming_ach_data.group_by(&:company_name).each do |name, iads|
    puts "Name: #{name}, IADs: #{iads.pluck(:id).join(',')}"
    yad = iads.max_by(&:effective_date)
    puts "YAD: #{yad.id}, #{yad.company_name}"
    yad.update(paycheck_stream: nil)
    upserter = PaycheckStreams::Upserter.new(
      # incoming_ach_datum: iads.order(effective_date: :desc).first
      incoming_ach_datum: iads.max_by(&:effective_date)
    )
    if dry_run
      csv << [stream.id, company_name, name,
              upserter.paycheck_detector.detected?, iads.count,
              iads.maximum(:effective_date)]
    else
      new_stream = upserter.stream

      puts "Old name: #{stream.company_name}, New name: #{new_stream.company_name}"
      iads.map { |i| i.update!(paycheck_stream_id: new_stream&.id) }

      csv << [stream.id, new_stream.id, company_name, name,
              upserter.paycheck_detector.detected?, iads.count,
              iads.maximum(:effective_date)]
    end
  end
end

def prod_handle_stream(stream, csv: nil)
  incoming_ach_data = stream.incoming_ach_data
  company_name = stream.company_name

  incoming_ach_data.group_by(&:company_name).each do |name, iads|
    csv << [stream.id, nil, company_name, name, nil, iads.count,
            iads.maximum(:effective_date).to_fs('YYYY/MM/DD')]
  end
end

streams = PaycheckStream.joins(:incoming_ach_data)
                        .group('paycheck_streams.id')
                        .having('COUNT(DISTINCT incoming_ach_data.company_name) > 1')

CSV.generate(headers: true) do |csv|
  csv << %w[
    existing_paycheck_stream_id
    new_paycheck_stream_id
    company_name
    new_company_name
    new_stream_detected
    incoming_ach_count
    last_occurrence_at
  ]
  streams.each do |stream|
    handle_stream(stream, csv:, dry_run: false)
  end
end
