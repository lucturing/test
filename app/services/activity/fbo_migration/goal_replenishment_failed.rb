module Activity
  module FboMigration
    class GoalReplenishmentFailed < Activity::Base
      include ApplicationHelper

      EVENT = 'goal_replenishment_failed'

      def process
        return if account.blank?

        alert =
          Alert.create(
            user: user,
            title: '⚠️  Your goal balances were not moved to your new account.',
            subtitle:
              "There weren't enough funds in your new account to move your #{goal_list}goal balances. Make another deposit to top up your goals!",
            event: EVENT,
            meta: meta.merge(grouping: 'overview'),
            team: account.team
          )
      end

      def goal_list
        nicknames = meta['unreplenished']
        return '' unless nicknames.present?
        first_three = nicknames.shift(3)
        last_bit = nicknames.present? ? "#{nicknames.length} more" : nil
        [*first_three, last_bit].compact.to_sentence + ' '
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
