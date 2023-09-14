module Webhooks
  class SamJob < ActiveJob::Base
    queue_as :chatbot

    def perform(id:)
      record = WebhookRecord.find_by(id: id)
      raise SafeJobRetryError unless record

      Sam::Responder.new(record: record).process
    end
  end
end
