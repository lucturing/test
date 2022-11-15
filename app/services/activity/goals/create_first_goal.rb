module Activity
  module Goals
    class CreateFirstGoal < Activity::Base
      include ApplicationHelper
      EVENT = 'create_first_goal_reminder'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        unless account.team.push_updates_to?(
                 user: user,
                 type: :push_balance_updates
               )
          return
        end
        return if user.goals.exists?
        return if Alert.where(user: user, event: EVENT, meta: meta).exists?

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            meta: meta.merge(grouping: 'transaction'),
            event: EVENT,
            team: account&.team
          )

        PushNotifications::ScheduleJob
          .set(wait: 1.day)
          .perform_later(
            activity_class_name: self.class.name,
            user_id: user.id,
            title: title,
            body: body,
            meta: alert.meta.merge(alert_id: alert.id)
          )
      end

      def self.send_push_to?(user:)
        !user.goals.exists?
      end

      def title
        if account.joint?
          'Be a goal digger 🏆'
        elsif account.individual?
          'Set up your first goal now 🏆'
        end
      end

      def body
        if account.joint?
          "Set up Team #{account&.team&.name&.possessive} first goal now."
        elsif account.individual?
          "#{user.first_name}, set up your first goal now."
        end
      end

      def process_async
        process
      end
    end
  end
end
