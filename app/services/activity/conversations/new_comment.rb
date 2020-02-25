module Activity
  module Conversations
    class NewComment < Activity::Base
      EVENT = 'new_comment'

      def comment
        @comment ||= Comment.find_by(id: meta['comment_id'])
      end

      def process
        return unless comment
        PushNotifications::Creator.new(
          user: user,
          title: "New Message",
          body: "New 💌 from #{comment.creator.first_name}",
          event: EVENT
        ).create if user.push_partner_alerts
        Alert.create(
          user: user,
          title: "New Message",
          subtitle: "New 💌 from #{comment.creator.first_name}",
          event: EVENT,
          meta: meta.except('async')
        )
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end