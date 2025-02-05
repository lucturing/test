module Webhooks
  class AstraJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      record = WebhookRecord.find_by(id:)
      raise SafeJobRetryError unless record

      Webhooks::Astra.new(record:, is_job: true).process
    end
  end
end
