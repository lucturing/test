module Traces
  class BackfillJob < ActiveJob::Base
    queue_as :ultralow

    def perform(id: nil)
      if id
        CardEvent.find_by(trace_id: id).touch_trace(force: true)
      else
        CardEvent
          .where(
            external_created_at:
              Time.parse('2023-01-01 00:00:00 UTC')...Time.parse(
                '2023-09-06 00:00:00 UTC'
              )
          )
          .group(:trace_id)
          .pluck(:trace_id)
          .each { |trace_id| BackfillJob.perform_later(id: trace_id) }
      end
    end
  end
end
