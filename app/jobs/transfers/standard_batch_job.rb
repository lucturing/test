module Transfers
  class StandardBatchJob < ActiveJob::Base
    queue_as :urgent

    def perform
      Transfer.enqueue_ready_standard_transfers
    end
  end
end
