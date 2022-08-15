module AccountApplications
  module ManualReview
    class DocumentationNeededJob < ActiveJob::Base
      queue_as :low

      def pushes
        {
          1 => 2.days.ago.beginning_of_day..2.days.ago.end_of_day,
          5 => 5.days.ago.beginning_of_day..5.days.ago.end_of_day,
          7 => 7.days.ago.beginning_of_day..7.days.ago.end_of_day
        }
      end

      def perform
        pushes.map do |push_part, range|
          send_push(push_part: push_part, range: range)
        end
      end

      def send_push(push_part:, range:)
        AccountApplication
          .where(created_at: range)
          .map do |user|
            needs_docs =
              user.person_applications.where(awaiting_documentation: true)
            next unless needs_docs.empty?

            ActivityEvent.create(
              user: user,
              event: Activity::AccountApplications::Reminder::EVENT,
              meta: {
                push_part: push_part,
                async: true
              }
            )
          end
      end
    end
  end
end
