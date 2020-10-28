module Webhooks
  class MailgunJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      record = WebhookRecord.find_by(id: id)
      raise SafeJobRetryError unless record

      Webhooks::Mailgun.new(record: record).process
    end
  end
end
