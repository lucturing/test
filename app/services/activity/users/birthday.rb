module Activity
  module Users
    class Birthday < Activity::Base
      EVENT = 'birthday'

      def process
        message = "And you thought we forgot. Here's to more cake! 🍰"
        PushNotifications::Creator.new(
          user: user,
          title: 'Happy Birthday',
          body: message,
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'overview')
        ).create
        Alert.create(
          user: user,
          title: 'Happy Birthday',
          subtitle: message,
          event: EVENT,
          meta: meta,
          expires_at: 7.days.from_now
        )
        UserMailer.birthday(user: user).deliver
      end

      def process_async
        process
      end
    end
  end
end
