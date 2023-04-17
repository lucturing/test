ACCOUNT_APPLICATION_ID = '????'

account_application = AccountApplication.find_by(id: ACCOUNT_APPLICATION_ID)
no_folder_ids = nil
begin
  no_folder_ids =
    account_application
      .person_applications
      .joins(:documentation_request)
      .where(documentation_requests: { folder_id: nil })
end

puts "Found #{no_folder_ids.count} person applications with no folder id"

no_folder_ids.each do |pa|
  doc_req = pa.documentation_request
  return if doc_req.sent_at.present?
  doc_req.requested_documents =
    Kyc::ManualReview::OutcomeMapper.new(
      pa.kyc_datum.outcome_reasons.presence || []
    ).human_readable
  doc_req.internal_note =
    "Automatically triggered by manual review for PersonApplication #{pa.id}"

  Kyc::ManualReview::FileRequestGenerator.new(doc_req).process

  if doc_req.reload.folder_id.present?
    DocumentationRequestMailer.application_manual_review(
      user: pa.user,
      doc_req: doc_req
    ).deliver

    doc_req.update(sent_at: Time.current)
    puts "Sent doc request for #{pa.id}; folder ID: #{doc_req.folder_id}"
  else
    raise StandardError, "No file request link for #{doc_req.id}"
  end
end

# require 'csv'
# require 'tempfile'

# to_check = []
# results =
#   CSV.generate do |csv|
#     csv << %w[
#       user_id
#       user_name
#       person_application_id
#       account_application_id
#       kyc_data_id
#       initial_processed_at
#       skip_reason
#     ]
#     KycDatum
#       .where(outcome: nil)
#       .where("alloy_full->'data'->>'outcome' = ?", 'Waiting for Docs')
#       .each do |kyc_data|
#         person_app = kyc_data.person_application
#         account_app = person_app&.account_application
#         user = person_app&.user
#         skip_reason = nil

#         if person_app.blank? || account_app.blank? || user.blank? ||
#              account_app.archived_at?
#           skip_reason = 'missing records'
#         end
#         unless account_app&.status == Treasury::Utils::MANUAL_REVIEW
#           skip_reason = 'no longer in manual review'
#         end

#         # Do not re-send another doc request
#         if person_app&.documentation_request.present?
#           skip_reason = 'doc req already sent'
#         end

#         row = [
#           user&.id,
#           user&.name,
#           person_app&.id,
#           account_app&.id,
#           kyc_data.id,
#           kyc_data.processed_at,
#           skip_reason || 'NONE'
#         ]
#         csv << row
#         next if skip_reason.present?

#         # unset processed timestamp and manually set outcome type
#         kyc_data.update!(processed_at: nil, outcome: 'Manual Review')
#         Kyc::Processor.new(kyc_data).process
#         to_check << person_app.id
#       end
#   end

# puts results

# puts 'Check these person applications in 3 minutes for the existence of related documentation requests:'
# puts to_check.join(',')
