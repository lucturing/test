module DeferredTransfers
  class ProcessorJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      DeferredTransfers::Processor.new(
        deferred_transfer: DeferredTransfer.find(id)
      ).process
    end
  end
end
