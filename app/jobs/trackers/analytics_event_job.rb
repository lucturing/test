module Trackers
  class AnalyticsEventJob < ActiveJob::Base
    queue_as :urgent

    def perform(id)
      evt = AnalyticsEvent.find_by(id: id)

      if evt
        ::Trackers::Mixpanel.new(evt).process if evt.target == 'mixpanel'
      else
        Trackers::AnalyticsEventJob.set(wait_until: 5.seconds.from_now)
          .perform_later(id)
      end
    end
  end
end
