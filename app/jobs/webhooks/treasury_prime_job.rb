module Webhooks
  class TreasuryPrimeJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      record = WebhookRecord.find_by(id: id)
      raise SafeJobRetryError unless record

      Webhooks::TreasuryPrime.new(record: record).process
    end
  end
end
