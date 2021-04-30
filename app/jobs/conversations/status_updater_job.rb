module Conversations
  class StatusUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform
      Conversation.where(
        code: [
          Conversation::SUPPORT_CODE,
          Conversation::PRODUCT_CODE,
          Conversation::LOCKED_CODE
        ]
      ).where(resolved_at: nil).where(
        status: [
          'read',
          'waiting on prod',
          'waiting on user',
          'waiting on radius'
        ]
      ).map do |convo|
        last = convo.comments.order(created_at: :desc).first
        if last.created_at.to_date >= 2.days.ago.to_date
          convo.update(status: 'in progress unread')
        end
      end
    end
  end
end
