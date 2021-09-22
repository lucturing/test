module Activity
  module FboMigration
    class GoalReplenishmentSucceeded < Activity::Base
      include ApplicationHelper

      EVENT = 'goal_replenishment_succeeded'

      def process
        return if account.blank?

        alert =
          Alert.create(
            user: user,
            title: '🎉 Your deposit was successful',
            subtitle:
              "We moved the money into your goals for you, so it's time for you to start using your brand new account.",
            event: EVENT,
            meta: meta.merge(grouping: 'overview'),
            team: account.team
          )
      end

      def process_async
        process
      end

      def account
        Account.find_by(id: meta['account_id'])
      end
    end
  end
end
