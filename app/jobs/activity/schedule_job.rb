module Activity
  class ScheduleJob < ActiveJob::Base
    queue_as :low

    def perform(event_name:, user_id:, meta: {})
      user = User.find(user_id)

      ActivityEvent.create(event: event_name, user: user, meta: meta)
    end
  end
end
