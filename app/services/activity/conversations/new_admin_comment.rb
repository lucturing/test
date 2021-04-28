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

        alert =
          if user.features.include?('alert_rollups_v2')
            Alerts::Comment.new(
              user: user,
              comment: comment,
              meta: meta.merge(grouping: 'messages')
            ).create_or_update
          else
            Alert.create(
              user: user,
              title: 'New 💌 from Zeta',
              subtitle: comment.stripped_body.truncate(20),
              event: EVENT,
              meta: meta.merge(grouping: 'messages'),
              source: comment.conversation
            )
          end

        PushNotifications::Creator.new(
          user: user,
          title: 'Zeta sent you a message',
          body: comment.stripped_body,
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'messages',
              badge_count: user.unread_conversations.for_chat.count,
              alert_id: alert.id
            )
        ).create

        @digest =
          MessageDigest.where(user: user, scope: 'admin').undelivered.order(
            :deliver_after
          ).last

        if @digest
          @digest.update(
            deliver_after: 10.minutes.from_now,
            comment_ids: (@digest.comment_ids + [meta['id']]).uniq
          )
        else
          @digest =
            MessageDigest.create(
              user: user,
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
