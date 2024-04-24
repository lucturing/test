module Traces
  class TouchJob < ActiveJob::Base
    queue_as :ultralow

    def perform(id: nil)
      if id
        Trace.find_by(id: id).update_from_sources
      else
        Trace
          .where(network: nil)
          .pluck(:id)
          .each { |id| TouchJob.perform_later(id: id) }
      end
    end
  end
end
