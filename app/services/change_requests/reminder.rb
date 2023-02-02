module ChangeRequests
  class Reminder
    def self.enqueue_all
      InfoChangeRequest
        .pending
        .where('created_at < ?', 24.hours.ago)
        .where(reminder_sent_at: nil)
        .find_each do |req|
          ChangeRequests::ReminderJob.perform_later(request_id: req.id)
        end
    end

    attr_reader :request

    def initialize(request:)
      @request = request
    end

    def process
      return unless request.pending? && request.assets.count.zero?

      request.send_reminder_email
    end
  end
end
