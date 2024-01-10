module Traces
  class BackfillJob < ActiveJob::Base
    queue_as :ultralow

    def perform(id: nil)
      if id
        CardEvent.where(trace_id: id).map { |ce| ce.touch_trace }
      else
        CardEvent
          .where(
            external_created_at:
              Time.parse('2023-01-01 00:00:00 UTC')...Time.parse(
                '2023-09-05 00:00:00 UTC'
              )
          )
          .group(:trace_id)
          .pluck(:trace_id)
          .each { |trace_id| BackfillJob.perform_later(id: trace_id) }
      end
    end
  end
end
