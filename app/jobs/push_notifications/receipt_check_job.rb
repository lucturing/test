module PushNotifications
  class ReceiptCheckJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      return if id.nil?
      log = PushNotificationLog.find_by(id: id)

      raise SafeJobRetryError unless log

      PushNotifications::ReceiptChecker.new(log: log).process
    rescue ActiveRecord::ConnectionTimeoutError
      fail
    end
  end
end
