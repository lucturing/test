module Canary
  class LowAsyncJob < ActiveJob::Base
    queue_as :low

    def perform(evt:, args: {})
      Canary::Feeder.trigger(evt, args)
    end
  end
end
