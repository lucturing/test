module Activity
  module Holidays
    class ValentinesDay < Activity::Base
      include ApplicationHelper

      EVENT = 'holiday_valentines_day'

      def process
        PushNotifications::Creator.new(
          user: user,
          title: "Happy Valentine's Day",
          body: "Here's some extra ❤️  today.",
          event: EVENT
        ).create
      end

      def process_async
        process
      end
    end
  end
end
