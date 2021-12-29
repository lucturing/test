module Kyc
  module ManualReview
    class DocRequestReminder
      attr_reader :doc_req

      def initialize(doc_req)
        @doc_req = doc_req
      end

      def process
        if doc_req.reminder_sent_at.present? || doc_req.sent_at.blank? ||
             doc_req.user.blank?
          return false
        end

        DocumentationRequestMailer.application_manual_review(
          user: doc_req.user,
          doc_req: doc_req,
          reminder: true
        ).deliver

        doc_req.update(reminder_sent_at: Time.current)
      end
    end
  end
end
