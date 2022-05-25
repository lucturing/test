module Activity
  module Users
    class UpgradeApp < Activity::Base
      EVENT = 'upgrade_app'

      def process
        title = "📣  See what's new."
        body = 'Tap to update your app and get the latest features.'
        alert =
          Alert.create(user: user, title: title, subtitle: body, event: EVENT)

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: meta.merge(grouping: 'upgrade_app', alert_id: alert.id)
        ).create
      end

      def process_async
        process
      end
    end
  end
end
