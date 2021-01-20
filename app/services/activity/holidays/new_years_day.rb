module Activity
  module Holidays
    class NewYearsDay < Activity::Base
      include ApplicationHelper

      EVENT = 'holiday_new_years_day'

      def process
        title = "Happy #{Time.now.utc.year}"
        body = "Here's to a little extra 💵 in your pockets."
        Alert.create(
          user: user,
          title: title,
          subtitle: body,
          event: EVENT,
          expires_at: 4.days.from_now
        )
        PushNotifications::Creator.new(
          user: user, title: title, body: body, event: EVENT
        ).create
      end

      def process_async
        process
      end
    end
  end
end
