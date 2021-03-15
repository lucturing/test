module Activity
  module Holidays
    class ValentinesDay < Activity::Base
      include ApplicationHelper

      EVENT = 'holiday_valentines_day'

      def process
        title = "Happy Valentine's Day"
        body =
          "Send #{
            user.partner&.first_name || 'your partner'
          } some love. Tap to send a love note."
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            expires_at: 2.days.from_now
          )
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta: meta.merge(alert_id: alert.id)
        ).create
      end

      def process_async
        process
      end
    end
  end
end
