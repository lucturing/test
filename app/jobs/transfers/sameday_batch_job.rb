module Transfers
  class SamedayBatchJob < ActiveJob::Base
    queue_as :urgent

    def perform
      Transfer.enqueue_ready_sameday_transfers
    end
  end
end
