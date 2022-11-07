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

        send_notification =
          if team.present?
            team.push_updates_to?(user: user, type: :push_partner_alerts)
          else
            user.team_memberships.any?(&:push_partner_alerts?)
          end

        if send_notification
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta: meta.merge(grouping: 'messages')
          ).create
        else
          @digest =
            MessageDigest
              .where(user: user)
              .undelivered
              .order(:deliver_after)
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

      private

      def team
        @team ||= comment.conversation.team
      end
    end
  end
end
