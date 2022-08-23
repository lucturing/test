module Activity
  module Cards
    class UseCardReminder < Activity::Base
      EVENT = 'use_card_reminder'

      def card
        @card ||= user.cards.find_by(id: meta['id'])
      end

      def process
        title = 'Give your Zeta card some love 💚'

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

        Mailchimp::Journeys.new(user: user, journey_name: 'card_usage_reminder')
          .process
      end

      def body
        if card.account.joint?
          'Using your Zeta 💳 is an easy way to simplify your shared expenses.'
        elsif card.account.individual?
          'Using your Zeta 💳 can help you get smarter about your personal money moves.'
        end
      end

      def process_async
        process
      end
    end
  end
end
