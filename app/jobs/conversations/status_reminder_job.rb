module Conversations
  class StatusReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      ::Conversation
        .where(reminder_date: Date.current)
        .where.not(status: 'reminder')
        .update_all(status: 'reminder',
                    updated_at: Time.current)
    end
  end
end
