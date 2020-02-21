module Activity
  class AsyncProcessJob < ActiveJob::Base
    queue_as :low

    def perform(activity_event_id:)
      Activity::Manager.new(
        activity_event: ActivityEvent.find_by(id: activity_event_id)
      ).process(skip_async: true)
    end
  end
end
