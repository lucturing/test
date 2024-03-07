module DeferredTransfers
  class ProcessorJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      DeferredTransfers::Processor.new(
        deferred_transfer: DeferredTransfer.find(id)
      ).process
    end
  end
end
