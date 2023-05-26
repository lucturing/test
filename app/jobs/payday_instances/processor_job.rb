module PaydayInstances
  class ProcessorJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      PaydayInstance.find_by(id: id).process(async: false)
    end
  end
end
