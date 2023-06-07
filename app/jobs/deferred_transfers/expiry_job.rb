module DeferredTransfers
  class ExpiryJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        obj = DeferredTransfer.find(id)
        DeferredTransfers::Expirer.new(deferred_transfer: obj).process
      else
        DeferredTransfer
          .expirable
          .pluck(:id)
          .map { |id| ExpiryJob.perform_later(id: id) }
      end
    end
  end
end
