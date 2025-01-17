module Activity
  module Conversations
    class NewAdminComment < Activity::Base
      EVENT = 'new_admin_comment'
      attr_reader :digest

      def comment
        @comment ||= Comment.find_by(id: meta['id'])
      end

      def process
        return unless comment

        PushNotifications::Creator.new(
          user:,
          title: 'Zeta sent you a message',
          body: comment.stripped_body.truncate(140),
          event: EVENT,
          meta: meta.merge(grouping: 'messages')
        ).create

        @digest =
          MessageDigest
          .where(user:, scope: 'admin')
          .undelivered
          .order(:deliver_after)
          .last

        if @digest
          @digest.update(
            deliver_after: 10.minutes.from_now,
            comment_ids: (@digest.comment_ids + [meta['id']]).uniq
          )
        else
          @digest =
            MessageDigest.create(
              user:,
              scope: 'admin',
              comment_ids: [meta['id']],
              deliver_after: 10.minutes.from_now
            )
        end
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
