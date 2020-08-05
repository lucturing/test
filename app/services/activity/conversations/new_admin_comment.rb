module Activity
  module Conversations
    class NewAdminComment < Activity::Base
      EVENT = 'new_admin_comment'

      def comment
        @comment ||= Comment.find_by(id: meta['id'])
      end

      def process
        return unless comment
        PushNotifications::Creator.new(
          user: user,
          title: 'Zeta sent you a message',
          body: comment.body,
          event: EVENT,
          meta: meta.merge(grouping: 'messages')
        ).create
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
