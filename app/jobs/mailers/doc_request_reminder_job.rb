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
        remindable_apps.each do |account_app|
          self.class.perform_later(id: account_app.id)
        end
      end
    end

    private

    attr_reader :retry_count, :id

    def send_reminder
      app = AccountApplication.find_by(id: id)
      begin
        Kyc::ManualReview::DocRequestReminder.new(account_application: app)
          .process
      rescue Kyc::ManualReview::DocRequestReminder::RetriableError => e
        if retry_count > MANUAL_RETRY_LIMIT
          ErrorLog.create(
            location: "#{self.class}#process",
            message: e.message,
            data: {
              retry_count: retry_count
            },
            source: app
          )
        else
          self
            .class
            .set(wait: 5.minutes)
            .perform_later(id: app.id, retry_count: retry_count + 1)
        end
      rescue Kyc::ManualReview::DocRequestReminder::FatalError => e
        ErrorLog.create(
          location: "#{self.class}#process",
          message: e.message,
          source: app
        )
        return false
      end
    end

    def remindable_apps
      @remindable_apps ||=
        AccountApplication.where(send_manual_review_reminders_on: Date.current)
    end
  end
end
