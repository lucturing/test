module BatchTrackers
  class ProcessorJob < ActiveJob::Base
    queue_as :transfers

    def perform(id:)
      batch = BatchTracker.find_by(id: id)
      if batch
        BatchTrackers::Processor.new(batch: batch).process
      else
        raise SafeJobRetryError.new
      end
    end
  end
end
