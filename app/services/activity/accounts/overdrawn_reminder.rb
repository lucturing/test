module Activity
  module Accounts
    class OverdrawnReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'overdrawn_reminder'
      TITLE = '⚠️Alert: Negative account balance.'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        return unless user.push_balance_updates && is_overdrawn?

        PushNotifications::Creator.new(
          user: user,
          title: TITLE,
          body:
            "Please transfer #{cents_to_dollars(overdrawn_difference)}
             into youraccount to bring your account positive. If you need help, message your Concierge.",
          event: EVENT,
          meta: meta.merge(grouping: 'overview', team_id: account.team&.id),
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def process_async
        process
      end

      def available_balance
        account.available_balance(realtime: true)
      end

      def is_overdrawn?
        available_balance < 0
      end

      def overdrawn_difference
        return unless is_overdrawn?
        available_balance.abs
      end
    end
  end
end
