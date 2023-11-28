module Counterparties
  class UnusedArchiverJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        UnusedArchiver.new(counterparty: Counterparty.find(id)).process
      else
        UnusedArchiver.enqueue_culling
      end
    end
  end
end
