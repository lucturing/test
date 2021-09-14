module Activity
  module FboMigration
    class GoalReplenishmentSucceeded < Activity::Base
      include ApplicationHelper

      EVENT = 'goal_replenishment_succeeded'

      def process
        alert =
          Alert.create(
            user: user,
            title: '🎉 Your deposit was successful',
            subtitle:
              "We moved the money into your goals for you, so it's time for you to start using your brand new account.",
            event: EVENT,
            meta: meta.merge(grouping: 'overview')
          )
      end

      def process_async
        process
      end
    end
  end
end
