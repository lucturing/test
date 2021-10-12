module Transfers
  class SamedayBatchJob < ActiveJob::Base
    queue_as :urgent

    def perform
      BatchSetup.new.enqueue_sameday_batch
    end
  end
end
