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
        enqueued = Transfer.enqueue_ready_transfers
        SlackNotifier.send(
          "Transfers: #{enqueued.count} transfers being submitted to Treasury",
          eng: ENV['SERVER_ENV'] != 'production'
        )
      end
    end
  end
end
