module Kyc
  module ManualReview
    class Notifier
      attr_reader :account_application
      delegate :person_applications, :id, to: :account_application

      def initialize(account_application:)
        @account_application = account_application
      end

      def process
        # add an attribute onto account applications for send_reminders_on date
        # this process method should use Date.today + 3.days.from_now and set that after figuring out
        # the documentation requests. the doc request reminder job should do
        # account application.where(send_reminders_on: Date.current)
        # should also then go from account application -> person application and send the
        # appropreate email reminders based on the person applications document request status

        # if all_doc_req_for_account_application.completed? send NOTHING.
        # if not_all are completed send mailerzs

        RedisMutex.with_lock("#{self.class.name}.handle_manual_review.#{id}") do
          if account_application.reload.manual_review_mailers_sent_at.present?
            return true
          end

          needs_docs = person_applications.where(awaiting_documentation: true)

          doesnt_need_docs =
            person_applications.where(awaiting_documentation: false)

          needs_docs.map do |pa|
            doc_req = request(pa)
            next if doc_req.sent_at.present?

            Kyc::ManualReview::FileRequestGenerator.new(doc_req).process

            doc_req.reload

            if doc_req.file_request_link.present?
              DocumentationRequestMailer.application_manual_review(
                user: pa.user,
                doc_req: doc_req
              ).deliver

              doc_req.update(sent_at: Time.current)
            else
              SystemLog.create(
                object: doc_req,
                context: 'error',
                event: 'kyc_data_request_send',
                message:
                  'Failed to process obtain file request link from Box.com integration',
                data: {
                  person_application_id: person_application.id
                }
              )
              next
            end
          end

          doesnt_need_docs.map do |pa|
            DocumentationRequestMailer.partner_manual_review(user: pa.user)
              .deliver
          end

          account_application.update(
            manual_review_mailers_sent_at: Time.current
          )
        end
      end

      private

      def request(person_application)
        DocumentationRequest.find_or_initialize_by(
          user: person_application.user,
          source: person_application,
          requested_documents:
            Kyc::ManualReview::OutcomeMapper.new(
              person_application.kyc_datum.outcome_reasons
            ).human_readable,
          internal_note:
            "Automatically triggered by manual review for PersonApplication #{person_application.id}"
        )
      end
    end
  end
end
