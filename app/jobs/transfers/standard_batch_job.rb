module Transfers
  class StandardBatchJob < ActiveJob::Base
    queue_as :urgent

    def perform
      BatchSetup.new.enqueue_standard_batch
    end
  end
end
