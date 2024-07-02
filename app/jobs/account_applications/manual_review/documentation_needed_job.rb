module AccountApplications
  module ManualReview
    class DocumentationNeededJob < ActiveJob::Base
      queue_as :low

      def pushes
        {
          'pt_1' => 2.days.ago.beginning_of_day..2.days.ago.end_of_day,
          'pt_2' => 5.days.ago.beginning_of_day..5.days.ago.end_of_day,
          'pt_3' => 7.days.ago.beginning_of_day..7.days.ago.end_of_day
        }
      end

      def perform
        pushes.map do |push_part, range|
          send_push(push_part:, range:)
        end
      end

      def send_push(push_part:, range:)
        account_apps =
          AccountApplication.where(
            created_at: range,
            status: Treasury::Utils::MANUAL_REVIEW,
            account_id: nil
          ).standard.not_archived

        account_apps.map do |account_app|
          needs_docs =
            account_app.person_applications.where(awaiting_documentation: true)
          next unless needs_docs.present?

          if account_app.standard?
            needs_docs.map do |person_app|
              ActivityEvent.create(
                user: person_app.user,
                event:
                  Activity::AccountApplications::ManualReview::DocumentationNeeded::EVENT,
                meta: {
                  push_part:,
                  async: true,
                  account_application_id: account_app.id
                }
              )
            end
          elsif account_app.companion?
            account_app.result_account.owners.each do |owner|
              ActivityEvent.create(
                user: owner,
                event:
                  Activity::AccountApplications::ManualReview::CompanionDocumentationNeeded::EVENT,
                meta: {
                  push_part:,
                  async: true,
                  account_application_id: account_app.id
                }
              )
            end
          end
        end
      end
    end
  end
end
