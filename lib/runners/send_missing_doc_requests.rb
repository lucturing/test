require 'csv'
require 'tempfile'

to_check = []
results =
  CSV.generate do |csv|
    csv << %w[
      user_id
      user_name
      person_application_id
      account_application_id
      kyc_data_id
      initial_processed_at
      skip_reason
    ]
    KycDatum
      .where(outcome: nil)
      .where("alloy_full->'data'->>'outcome' = ?", 'Waiting for Docs')
      .each do |kyc_data|
        person_app = kyc_data.person_application
        account_app = person_app&.account_application
        user = person_app&.user
        skip_reason = nil

        if person_app.blank? || account_app.blank? || user.blank? ||
             account_app.archived_at?
          skip_reason = 'missing records'
        end
        unless account_app&.status == Treasury::Utils::MANUAL_REVIEW
          skip_reason = 'no longer in manual review'
        end

        # Do not re-send another doc request
        if person_app&.documentation_request.present?
          skip_reason = 'doc req already sent'
        end

        row = [
          user&.id,
          user&.name,
          person_app&.id,
          account_app&.id,
          kyc_data.id,
          kyc_data.processed_at,
          skip_reason || 'NONE'
        ]
        csv << row
        next if skip_reason.present?

        # unset processed timestamp and manually set outcome type
        kyc_data.update!(processed_at: nil, outcome: 'Manual Review')
        Kyc::Processor.new(kyc_data).process
        to_check << person_app.id
      end
  end

puts results

puts 'Check these person applications in 3 minutes for the existence of related documentation requests:'
puts to_check.join(',')
