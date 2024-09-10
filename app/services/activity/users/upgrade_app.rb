module Activity
  module Users
    class UpgradeApp < Activity::Base
      EVENT = 'upgrade_app'

      def process
        title = "📣  See what's new."
        body = 'Bill Reserve has a new look. Tap here to update your app & get the latest features.'

        PushNotifications::Creator.new(
          user:,
          title:,
          body:,
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: meta.merge(grouping: 'upgrade_app')
        ).create
      end

      def process_async
        process
      end
    end
  end
end
