module Canary
  class UrgentAsyncJob < ActiveJob::Base
    queue_as :urgent

    def perform(evt:, args: {})
      Canary::Feeder.trigger(evt, args)
    end
  end
end
