module Activity
  module Cards
    class UseCardReminder < Activity::Base
      EVENT = 'use_card_reminder'

      def process
        PushNotifications::Creator.new(
          user: user,
          title: "Ready to rumble?",
          body: 'Use your Zeta 💳 for your shared money & let us handle the grunt work.',
          meta: meta.merge(grouping: 'overview'),
          event: EVENT
        ).create
        # add the email to use their card
        CardMailer.use_card_reminder(user: user).deliver
      end

      def process_async
        process
      end
    end
  end
end