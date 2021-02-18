module Predictive
  class TransDeriverJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      pi = PredictionItem.find_by(id: id)
      raise SafeJobRetryError unless pi

      Predictive::TransDeriver.new(item: pi).process
    end
  end
end
