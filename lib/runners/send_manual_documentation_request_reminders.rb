require 'csv'
require 'tempfile'

results =
  CSV.generate do |csv|
    csv << %w[user_id user_name applied_at partner_name who_needs_docs]
    AccountApplication
      .not_archived
      .where(status: Treasury::Utils::MANUAL_REVIEW)
      .each do |aa|
        who_needs_docs = nil

        if aa.person_applications.none?(&:awaiting_documentation?)
          next
        elsif aa.person_applications.all?(&:awaiting_documentation?)
          aa.person_applications.each do |pa|
            # DocumentationRequestMailer.manually_sent_reminder(
            #   user: pa.user,
            #   doc_req: pa.documentation_request,
            # ).deliver
            user = pa.user
            row = [
              user&.id,
              user&.name,
              aa&.created_at,
              user&.partner&.name,
              'manually_sent_reminder',
              'both'
            ]
            csv << row
          end
        else
          aa.person_applications.each do |pa|
            # if pa.awaiting_documentation?
            #   DocumentationRequestMailer.manually_sent_reminder(
            #     user: pa.user,
            #     doc_req: pa.documentation_request
            #   ).deliver
            # else
            #   DocumentationRequestMailer.manually_sent_partner_reminder(
            #     user: pa.user
            #   ).deliver
            # end
            user = pa.user
            row = [
              user&.id,
              user&.name,
              aa&.created_at,
              user&.partner&.name,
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
