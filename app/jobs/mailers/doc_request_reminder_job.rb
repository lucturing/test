module Mailers
  class DocRequestReminderJob < ActiveJob::Base
    MANUAL_RETRY_LIMIT = 5
    queue_as :low
    def perform(id: nil, retry_count: 0)
      @id = id
      @retry_count = retry_count
      if id.present?
        send_reminder
      else
        remindable_requests.each { |req| self.class.perform_later(id: req.id) }
      end
    end

    private

    attr_reader :retry_count, :id

    def send_reminder
      doc_req = DocumentationRequest.find_by(id: id)
      begin
        Kyc::ManualReview::DocRequestReminder.new(doc_req).process
      rescue Kyc::ManualReview::DocRequestReminder::RetriableError => e
        if retry_count > MANUAL_RETRY_LIMIT
          ErrorLog.create(
            location: "#{self.class}#process",
            message: e.message,
            data: {
              retry_count: retry_count
            },
            source: doc_req
          )
        else
          self
            .class
            .set(wait: 5.minutes)
            .perform_later(id: doc_req.id, retry_count: retry_count + 1)
        end
      rescue Kyc::ManualReview::DocRequestReminder::FatalError => e
        ErrorLog.create(
          location: "#{self.class}#process",
          message: e.message,
          source: doc_req
        )
        return false
      end
    end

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
