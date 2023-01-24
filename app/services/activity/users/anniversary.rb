module Activity
  module Users
    class Anniversary < Activity::Base
      EVENT = 'anniversary'

      def process
        message =
          "We're all celebrating you and #{
            user.onboarding_partner&.first_name || 'your partner'
          } today! 🍾"

        PushNotifications::Creator.new(
          user: user,
          title: 'Happy Anniversary',
          body: message,
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: meta.merge(grouping: 'overview')
        ).create
        Mailchimp::Journeys.new(user: user, journey_name: 'anniversary').process
      end

      def process_async
        process
      end
    end
  end
end
