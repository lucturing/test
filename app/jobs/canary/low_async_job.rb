module Canary
  class LowAsyncJob < ActiveJob::Base
    queue_as :low

    def perform(evt:, args: '{}')
      Canary::Feeder.trigger(evt, JSON.parse(args))
    end
  end
end
