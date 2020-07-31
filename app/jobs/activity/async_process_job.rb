module Activity
  class AsyncProcessJob < ActiveJob::Base
    queue_as :low

    def perform(activity_event_id:)
      evt = ActivityEvent.find_by(id: activity_event_id)
      if evt
        Activity::Manager.new(activity_event: evt).process(skip_async: true)
      else
        AsyncProcessJob.perform_later(activity_event_id: activity_event_id)
      end
    end
  end
end
