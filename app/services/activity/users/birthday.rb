module Activity
  module Users
    class Birthday < Activity::Base
      EVENT = 'birthday'

      def process
        title = "Happy Birthday #{user.first_name}"
        message = "And you thought we forgot. Here's to more cake! 🍰"
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: message,
            event: EVENT,
            meta: meta,
            expires_at: 7.days.from_now
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: message,
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'overview', alert_id: alert.id)
        ).create
        Mailchimp::Journeys.new(user: user, journey_name: 'birthday').process
      end

      def process_async
        process
      end
    end
  end
end
