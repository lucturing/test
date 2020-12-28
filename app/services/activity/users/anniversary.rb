module Activity
  module Users
    class Anniversary < Activity::Base
      EVENT = 'anniversary'

      def process
        message =
          "We're all celebrating you and #{
            user.partner&.first_name || 'your partner'
          } today! 🍾"
        PushNotifications::Creator.new(
          user: user,
          title: 'Happy Anniversary',
          body: message,
          event: EVENT,
          no_rollup: true,
          meta: meta.merge(grouping: 'overview')
        ).create
        Alert.create(
          user: user,
          title: 'Happy Anniversary',
          subtitle: message,
          event: EVENT,
          expires_at: 7.days.from_now
        )
        UserMailer.anniversary(user: user).deliver
      end

      def process_async
        process
      end
    end
  end
end
