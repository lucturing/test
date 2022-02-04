module Kyc
  module ManualReview
    class DocRequestReminder
      class FatalError < StandardError
      end
      class RetriableError < StandardError
      end

      attr_reader :doc_req

      def initialize(doc_req)
        @doc_req = doc_req
      end

      def process
        return false unless eligible_for_send?

        if docs_no_longer_required? || docs_uploaded?
          doc_req.update(completed_at: completed_at)
          return false
        end

        DocumentationRequestMailer.application_manual_review(
          user: doc_req.user,
          doc_req: doc_req,
          reminder: true
        ).deliver

        partner =
          doc_req
            .user
            .person_applications
            .first
            .account_application
            .person_applications
            .where(awaiting_documentation: false)
            .first
            .user

        DocumentationRequestMailer.partner_manual_review(user: partner).deliver

        doc_req.update(reminder_sent_at: Time.current)
      end

      private

      def eligible_for_send?
        doc_req.reminder_sent_at.blank? && doc_req.sent_at.present? &&
          doc_req.user.present?
      end

      def docs_uploaded?
        if doc_req.folder_id.blank?
          raise FatalError,
                "Folder ID is missing from DocumentationRequest #{doc_req.id}"
        end

        box_api_response.data.item_collection.present? &&
          box_api_response.data.item_collection.fetch('total_count') > 0
      end

      def docs_no_longer_required?
        if doc_req.source.is_a?(PersonApplication)
          account_app = doc_req.source&.account_application
          if account_app.blank? ||
               account_app.status != Treasury::Utils::MANUAL_REVIEW ||
               account_app.archived_at.present? || account_app&.account.present?
            return true
          end
          false
        else
          true
        end
      end

      def completed_at
        if docs_no_longer_required?
          doc_req.source&.account_application&.updated_at || Time.current
        else
          box_api_response.data.content_modified_at
        end
      end

      def box_api_response
        @box_api_response ||=
          begin
            retry_count = 0
            response = nil
            while !response&.success?
              if retry_count >= 5
                raise(
                  RetriableError,
                  "Box API could not be reached successfully (status #{response.status || 'unknown'})."
                )
              end

              response =
                Vault::Client
                  .new(context: nil)
                  .box_folder_api
                  .get(id: doc_req.folder_id)
              retry_count += 1
            end
            response
          end
      end
    end
  end
end
