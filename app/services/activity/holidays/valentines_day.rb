module Activity
  module Holidays
    class ValentinesDay < Activity::Base
      include ApplicationHelper

      EVENT = 'holiday_valentines_day'

      def process
        title = 'Happy Valentines Day ❤️'
        body =
          "Send #{user.partners.present? ? user.partners.map(&:first_name).to_sentence : 'your partner'} some love."

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          priority: 'high'
        ).create
      end

      def process_async
        process
      end
    end
  end
end
