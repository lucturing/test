module ChangeRequests
  class ReminderJob < ActiveJob::Base
    queue_as :low

    def perform(request_id: nil)
      if request_id
        ChangeRequests::Reminder.new(
          request: InfoChangeRequest.find(request_id)
        ).process
      else
        ChangeRequests::Reminder.enqueue_all
      end
    end
  end
end
