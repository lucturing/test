module Transfers
  class StatusUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(transfer_id: nil)
      if transfer_id
        xfer = Transfer.find_by(id: transfer_id)
        unless xfer
          raise Transfers::ProcessingError.new(
                  "id #{transfer_id} could not be found"
                )
        end
        Treasury::Ach.new.update(id: xfer.tp_id)
      else
        Transfer.enqueue_status_checks
      end
    end
  end
end
