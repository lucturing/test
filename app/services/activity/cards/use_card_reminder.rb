module Activity
  module Cards
    class UseCardReminder < Activity::Base
      EVENT = 'use_card_reminder'

      def card
        @card ||= Card.find_by(id: meta['id'])
      end

      def process
        !card || card&.account&.miser? ? handle_miser : handle_other
      end

      def handle_miser
        title = 'Give your Zeta card some love 💚'
        body =
          'Using your Zeta 💳 is an easy way to simplify your joint expenses'

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            meta: meta.merge(grouping: 'overview'),
            team: card.account&.team
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          meta:
            meta.merge(
              grouping: 'overview',
              alert_id: alert.id,
              team_id: card.account&.team&.id
            ),
          event: EVENT
        ).create

        # add the email to use their card
        CardMailer.use_card_reminder(user: user).deliver
      end

      def handle_other
        unless card.activated?
          FboOptInMailer.card_activation_reminder(user: user).deliver
        end
      end

      def process_async
        process
      end
    end
  end
end
