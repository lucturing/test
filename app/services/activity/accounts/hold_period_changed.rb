module Activity
  module Accounts
    class HoldPeriodChanged < Activity::Base
      include ApplicationHelper

      EVENT = 'hold_period_changed'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle:
              'So we gave you a little upgrade. Your transfer and mobile check deposit hold period has been lowered to 2 business days.',
            event: EVENT,
            team: account&.team
          )

        if user.push_tokens.present?
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: 'So we gave you a little upgrade.',
            event: EVENT,
            meta:
              meta.merge(
                alert_id: alert.id,
                grouping: 'alerts',
                team_id: account&.team&.id
              )
          ).create
        end
      end

      def process_async
        process
      end

      private

      def title
        'We think you’re special 😍'
      end
    end
  end
end
