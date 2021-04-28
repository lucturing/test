module Activity
  module Conversations
    class NewComment < Activity::Base
      attr_reader :digest
      EVENT = 'new_comment'

      def comment
        @comment ||= Comment.find_by(id: meta['id'])
      end

      def title
        "#{comment.creator.first_name} sent you a message"
      end

      def body
        comment.stripped_body.truncate(100)
      end

      def process
        return unless comment
        if user.push_partner_alerts
          alert =
            if user.features.include?('alert_rollups_v2')
              Alerts::Comment.new(
                user: user, comment: comment, meta: meta.except('async')
              ).create_or_update
            else
              Alert.create(
                user: user,
                title: title,
                subtitle: body,
                event: EVENT,
                meta: meta.except('async'),
                source: comment.conversation
              )
            end

          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'messages',
                badge_count: user.unread_conversations.for_chat.count,
                alert_id: alert.id
              )
          ).create
        else
          @digest =
            MessageDigest.where(user: user).undelivered.order(:deliver_after)
              .last
          if digest
            digest.update(
              comment_ids: (digest.comment_ids + [meta['id']]).uniq,
              deliver_after: 10.minutes.from_now
            )
          else
            @digest =
              MessageDigest.create(
                user: user,
                comment_ids: [meta['id']],
                deliver_after: 10.minutes.from_now
              )
          end
        end
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
