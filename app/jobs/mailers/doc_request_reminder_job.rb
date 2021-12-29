module Mailers
  class DocRequestReminderJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id.present?
        doc_req = DocumentationRequest.find_by(id: id)
        Kyc::ManualReview::DocRequestReminder.new(doc_req).process
      else
        remindable_requests.each { |req| self.class.perform_later(id: req.id) }
      end
    end

    private

    def remindable_requests
      @remindable_requests ||=
        begin
          three_days_ago = Date.current - 3.days

          DocumentationRequest.where(
            sent_at: three_days_ago.beginning_of_day..three_days_ago.end_of_day,
            reminder_sent_at: nil,
            completed_at: nil
          )
        end
    end
  end
end
