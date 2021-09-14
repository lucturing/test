module Activity
  module FboMigration
    class GoalReplenishmentFailed < Activity::Base
      include ApplicationHelper

      EVENT = 'goal_replenishment_failed'

      def process
        alert =
          Alert.create(
            user: user,
            title: '⚠️  Your goal balances were not moved to your new account.',
            subtitle:
              "There weren't enough funds in your new account to move your goal balances. Make another deposit to top up your goals!",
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
