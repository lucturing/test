module InternalAdjustments
  class ProcessorJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      ia = InternalAdjustment.find_by(id: id)
      raise SafeJobRetryError unless ia
      ia.process
    end
  end
end
