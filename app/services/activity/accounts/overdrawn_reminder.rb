module Activity
  module Accounts
    class OverdrawnReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'overdrawn_reminder'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        return unless user.push_balance_updates

        PushNotifications::Creator.new(
          user: user,
          title: TITLE,
          body: body,
          event: EVENT,
          meta: meta.merge(grouping: 'overview', team_id: account.team&.id),
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def process_async
        process
      end

      def title
        '⚠️Alert: Negative account balance.'
      end

      def body
        "Please transfer #{cents_to_dollars(overdrawn_difference)}
        into youraccount to bring your account positive. If you need help, message your Concierge."
      end
    end
  end
end
