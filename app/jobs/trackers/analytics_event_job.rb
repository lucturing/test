module Trackers
  class AnalyticsEventJob < ActiveJob::Base
    queue_as :urgent

    def perform(id)
      evt = AnalyticsEvent.find_by(id: id)

      if evt
        evt.syndicate
        evt.update_analytics_profile
      else
        Trackers::AnalyticsEventJob
          .set(wait_until: 5.seconds.from_now)
          .perform_later(id)
      end
    end
  end
end
