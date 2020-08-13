module Webhooks
  class MandrillJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      record = WebhookRecord.find_by(id: id)
      raise SafeJobRetryError unless record

      Webhooks::Mandrill.new(record: record).process
    end
  end
end
