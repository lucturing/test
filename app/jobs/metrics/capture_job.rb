module Metrics
  class CaptureJob < ActiveJob::Base
    queue_as :low

    def perform(
      range: 'day',
      starts_at: Time.current.beginning_of_day,
      ends_at: Time.current.end_of_day
    )
      metric =
        AppMetric.find_by(range: range, starts_at: starts_at, ends_at: ends_at)
      metric ? metric.capture : AppMetric.today # does capture for us
    end
  end
end
