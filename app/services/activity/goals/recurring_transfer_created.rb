module Activity
  module Goals
    class RecurringTransferCreated < Activity::Base
      EVENT = 'goal_recurring_transfer_created'

      def process
        goal = user.goals.find_by(id: meta['id'])
        return unless goal
        title =
          "#{goal.creator.first_name} setup an auto-save for #{
            goal.nickname
          } goal."
        Alert.create(
          user: user,
          title: title,
          subtitle: 'See goal.',
          event: EVENT,
          meta: meta,
          source: goal
        )
        if user.push_partner_alerts
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: 'Tap to view',
            event: EVENT,
            meta: meta.merge(grouping: 'goals')
          ).create
        end
      end

      def process_async
        process
      end
    end
  end
end
