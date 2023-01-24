require 'csv'
require 'tempfile'

results =
  CSV.generate do |csv|
    csv << %w[user_id user_name applied_at partner_name who_needs_docs]

    # Target those who
    # Started their application after April 14
    # Submitted their app by May 21
    # Have been in manual review for at least four days
    AccountApplication
      .not_archived
      .where(status: Treasury::Utils::MANUAL_REVIEW)
      .where('created_at < ?', Date.parse('May 21, 2022'))
      .each do |aa|
        next if aa.person_applications.none?(&:awaiting_documentation?)
        if aa.person_applications.any? do |pa|
             pa.kyc_datum&.processed_at? &&
               pa.kyc_datum&.processed_at > 4.days.ago
           end
          next
        end
        if aa.person_applications.any? do |pa|
             pa.user.created_at < Date.parse('April 14, 2022')
           end
          next
        end

        if aa.person_applications.all?(&:awaiting_documentation?)
          aa.person_applications.each do |pa|
            DocumentationRequestMailer.manually_sent_reminder(
              user: pa.user,
              doc_req: pa.documentation_request
            ).deliver
            user = pa.user
            row = [
              user&.id,
              user&.name,
              aa&.created_at,
              user&.onboarding_partner&.name,
              'manually_sent_reminder',
              'both'
            ]
            csv << row
          end
        else
          aa.person_applications.each do |pa|
            if pa.awaiting_documentation?
              DocumentationRequestMailer.manually_sent_reminder(
                user: pa.user,
                doc_req: pa.documentation_request
              ).deliver
            else
              DocumentationRequestMailer.manually_sent_partner_reminder(
                user: pa.user
              ).deliver
            end
            user = pa.user
            row = [
              user&.id,
              user&.name,
              aa&.created_at,
              user&.onboarding_partner&.name,
              if pa.awaiting_documentation?
                'manually_sent_reminder'
              else
                'manually_sent_partner_reminder'
              end,
              pa.awaiting_documentation? ? 'self' : 'partner'
            ]
            csv << row
          end
        end
      end
  end

puts results
