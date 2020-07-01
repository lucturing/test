module Transfers
  class SubmittalJob < ActiveJob::Base
    queue_as :urgent

    def perform(transfer_id: nil)
      if transfer_id
        xfer = Transfer.find_by(id: transfer_id)
        unless xfer
          raise Transfers::ProcessingError.new(
                  "id #{transfer_id} could not be found"
                )
        end
        Transfers::Processor.new(transfer: xfer).process
      else
        Transfer.enqueue_ready_transfers
      end
    end
  end
end
