module Kyc
  module ManualReview
    class Notifier
      attr_reader :kyc_datum, :request

      delegate :person_application, to: :kyc_datum
      delegate :user, to: :person_application

      def initialize(kyc_datum, request)
        @kyc_datum = kyc_datum
      end

      def process
        RedisMutex.with_lock(
          "#{self.class.name}.handle_manual_review.#{kyc_datum.id}"
        ) do
          return true if request.sent_at.present?

          account_application = person_application.account_application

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
        end
      end
    end
  end
end
