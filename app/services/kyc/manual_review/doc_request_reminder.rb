module Kyc
  module ManualReview
    class DocRequestReminder
      NEEDS_DOCS_JOURNEY = 'manual_review_reminder_self'
      PARTNER_NEEDS_DOCS_JOURNEY = 'manual_review_reminder_partner'

      class FatalError < StandardError
      end

      class RetriableError < StandardError
      end

      attr_reader :account_application

      def initialize(account_application:)
        @account_application = account_application
      end

      def process
        return unless documentation_requests.present?

        send_reminders
        send_partner_reminders if account_application.standard?
      rescue DocumentationRequests::Folder::FetchError => e
        raise RetriableError, e
      rescue ArgumentError => e
        raise FatalError, e
      end

      private

      def send_reminders
        awaiting_docs.each do |pa|
          doc_req = pa.documentation_request
          if account_application.standard?
            if doc_req.can_send_followup_reminder?
              # If they've already received one reminder, trigger the MC journey
              Mailchimp::Journeys.new(
                user: pa.user,
                journey_name: NEEDS_DOCS_JOURNEY
              ).process
            else
              DocumentationRequestMailer.application_manual_review(
                user: pa.user,
                doc_req:,
                reminder: true
              ).deliver

            end
          elsif account_application.companion?
            account = doc_req.source&.account_applications&.last&.result_account
            companion = pa.user
            account.owners.each do |owner|
              DocumentationRequestMailer.companion_manual_review(
                user: owner,
                companion:,
                doc_req: documentation_request
              ).deliver
            end
            # also send it to the companion
            DocumentationRequestMailer.companion_manual_review(
              user: companion,
              companion:,
              doc_req: documentation_request
            ).deliver
          end
          doc_req.update(reminder_sent_at: Time.current)
        end
      end

      def send_partner_reminders
        not_awaiting_docs.each do |pa|
          if documentation_requests.any?(&:can_send_followup_reminder?)
            Mailchimp::Journeys.new(
              user: pa.user,
              journey_name: PARTNER_NEEDS_DOCS_JOURNEY
            ).process
          else
            DocumentationRequestMailer.partner_manual_review(
              user: pa.user,
              account_application:
            ).deliver
          end
        end
      end

      def documentation_requests
        @documentation_requests ||=
          account_application.documentation_requests.select do |dr|
            dr.can_send_reminder? || dr.can_send_followup_reminder?
          end
      end

      def not_awaiting_docs
        @not_awaiting_docs ||=
          account_application.person_applications.where(
            awaiting_documentation: false
          )
      end

      def awaiting_docs
        @awaiting_docs ||=
          account_application.person_applications.where(
            awaiting_documentation: true
          )
      end
    end
  end
end
