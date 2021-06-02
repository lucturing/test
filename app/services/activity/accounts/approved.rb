module Activity
  module Accounts
    class Approved < Activity::Base
      EVENT = 'account_approved'

      def process
        alert =
          Alert.create(user: user, title: title, subtitle: body, event: EVENT)

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: push_body,
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'messages', alert_id: alert.id),
          priority: 'high'
        ).create

        AnalyticsEvent.create(
          pfm_identity: user.reportable_identity,
          name: 'application-submitted',
          data: { response: 'pass' },
          source: 'ruby',
          target: 'mixpanel'
        )
        AccountApplicationMailer.approved(user).deliver
      end

      def process_async
        process
      end

      def title
        'Welcome to Zeta Joint Cards 🎉'
      end

      def body
        "We can’t wait to make your life a whole lot easier. We'll keep you updated with important notifications here."
      end

      def push_body
        'We can’t wait to make your life a whole lot easier.'
      end
    end
  end
end
