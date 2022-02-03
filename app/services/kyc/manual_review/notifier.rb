module Kyc
  module ManualReview
    class Notifier
      attr_reader :kyc_datum

      delegate :person_application, to: :kyc_datum
      delegate :user, to: :person_application

      def initialize(kyc_datum)
        @kyc_datum = kyc_datum
      end

      def process
        RedisMutex.with_lock(
          "#{self.class.name}.handle_manual_review.#{kyc_datum.id}"
        ) do
          account_application = person_application.account_application

          if request.sent_at.present? ||
               account_application.manual_review_mailers_sent_at.present? ||
               account_application.Kyc::ManualReview::FileRequestGenerator.new(
                 request
               ).process
            return true
          end

          if request.reload.file_request_link.present?
            DocumentationRequestMailer.application_manual_review(
              user: user,
              doc_req: request
            ).deliver

            partner =
              account_application
                .person_applications
                .where(awaiting_documentation: false)
                .first
                .user

            DocumentationRequestMailer.partner_manual_review(user: partner)
              .deliver

            request.update(sent_at: Time.current)
          else
            SystemLog.create(
              object: kyc_datum,
              context: 'error',
              event: 'kyc_data_request_send',
              message:
                'Failed to process obtain file request link from Box.com integration',
              data: {
                kyc_datum_id: kyc_datum.id,
                person_application_id: person_application.id,
                object_id: kyc_datum.object_id,
                outcome: kyc_datum.outcome
              }
            )
            return false
          end
          person_application.update(awaiting_documentation: true)
        end
      end

      private

      def request
        @request ||=
          DocumentationRequest.find_or_initialize_by(
            user: person_application.user,
            source: person_application,
            requested_documents:
              Kyc::ManualReview::OutcomeMapper.new(kyc_datum.outcome_reasons)
                .human_readable,
            internal_note:
              "Automatically triggered by manual review for PersonApplication #{person_application.id}"
          )
      end
    end
  end
end
