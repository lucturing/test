module Activity
  module Cards
    class UseCardReminder < Activity::Base
      EVENT = 'use_card_reminder'

      def process
        title = 'Give your Zeta card some love 💚'
        body =
          'Using your Zeta 💳 is an easy way to simplify your joint expenses'

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            meta: meta.merge(grouping: 'overview')
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          meta: meta.merge(grouping: 'overview', alert_id: alert.id),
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
