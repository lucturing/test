module Transfers
  class SamedayBatchJob < ActiveJob::Base
    queue_as :urgent

    def perform
      BatchSetup.enqueue_sameday_batch
    end
  end
end
