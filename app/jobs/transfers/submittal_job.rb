module Transfers
  class SubmittalJob < ActiveJob::Base
    queue_as :transfers

    def perform(transfer_id:)
      xfer = Transfer.find_by(id: transfer_id)
      raise SafeJobRetryError unless xfer
      Transfers::Processor.new(transfer: xfer).process
    end
  end
end
