module Conversations
  class StatusReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      convos =
        ::Conversation
          .where.not(reminder_date: nil)
          .where.not(status: 'reminder')
      convos.map do |convo|
        if convo.reminder_date == Date.today
          convo.update(status: 'reminder')
        else
          next
        end
      end
    end
  end
end
