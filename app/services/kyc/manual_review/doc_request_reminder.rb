module Kyc
  module ManualReview
    class DocRequestReminder
      attr_reader :doc_req

      def initialize(doc_req)
        @doc_req = doc_req
      end

      def process
        # return false unless doc_req.present?
        return false if doc_req.reminder_sent_at.present?
        return false unless doc_req.sent_at.present?

        user = User.find_by(id: doc_req.user.id)

        return false unless user.present?

        DocumentationRequestMailer.application_manual_review(
          user: user,
          doc_req: doc_req,
          reminder: true
        ).deliver

        doc_req.update(reminder_sent_at: Time.current)
      end
    end
  end
end
