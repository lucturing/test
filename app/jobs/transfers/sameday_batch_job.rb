module Transfers
  class SamedayBatchJob < ActiveJob::Base
    queue_as :urgent

    def perform
      BatchProcessor.enqueue_sameday_batch
    end
  end
end
