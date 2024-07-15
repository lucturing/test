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
        remindable_apps
          .or(reminded_one_week_ago_apps)
          .each { |account_app| self.class.perform_later(id: account_app.id) }
      end
    end

    private

    attr_reader :retry_count, :id

    def send_reminder
      app = AccountApplication.find_by(id:)
      begin
        Kyc::ManualReview::DocRequestReminder.new(account_application: app)
                                             .process
      rescue Kyc::ManualReview::DocRequestReminder::RetriableError => e
        if retry_count > MANUAL_RETRY_LIMIT
          ErrorLog.create(
            location: "#{self.class}#process",
            message: e.message,
            data: {
              retry_count:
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
        false
      end
    end

    def remindable_apps
      @remindable_apps ||=
        AccountApplication.where(send_manual_review_reminders_on: Date.current)
    end

    def reminded_one_week_ago_apps
      # We want to send reminders at 3 days & 10 days past application
      # send_manual_review_reminders_on gets set to 3 days;
      # 7 days after (1 week) we send the next reminder
      @reminded_one_week_ago_apps ||=
        AccountApplication.where(send_manual_review_reminders_on: 1.week.ago)
    end
  end
end
