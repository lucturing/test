module Transfers
  class UpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(transfer_id: nil)
      if transfer_id
        xfer = Transfer.find_by(id: transfer_id)
        raise SafeJobRetryError unless xfer

        Updater.new(transfer: xfer).process
      else
        Transfers::BatchProcessor.enqueue_status_checks
      end
    end
  end
end
