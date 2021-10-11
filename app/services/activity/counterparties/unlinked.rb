module Activity
  module Counterparties
    class Unlinked < Activity::Base
      include ApplicationHelper

      EVENT = 'counterparty_unlinked'

      def counterparty
        @counterparty ||= user.counterparties.find_by(id: meta['id'])
      end

      def process
        return false if counterparty.nil? || counterparty.linked

        title = "⚠️ Alert: Your #{counterparty.name} account is unlinked."

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle:
              "We lost connection to your #{
                counterparty.name
              } account. Relink to update.",
            event: EVENT,
            meta: meta.merge(grouping: 'counterparties')
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: 'Tap for more details',
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'counterparties',
              alert_id: alert.id,
              team_id: counterparty&.account&.team&.id
            ),
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def process_async
        process
      end
    end
  end
end
