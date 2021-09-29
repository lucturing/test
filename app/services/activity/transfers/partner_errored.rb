module Activity
  module Transfers
    class PartnerErrored < Activity::Base
      include ApplicationHelper

      EVENT = 'partner_transfer_errored'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def alert_body
        "#{transfer.creator.first_name.possessive} #{transfer_frequency}#{
          cents_to_dollars_string transfer.amount_in_cents
        } transfer was canceled."
      end

      def process
        return unless transfer
        return if transfer.creator_id == user.id

        alert =
          Alert.create(
            user: user,
            title:
              "⚠️ Alert: #{
                transfer.creator.first_name.possessive
              } transfer was canceled.",
            subtitle: alert_body,
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers'),
            team: transfer.account.team
          )
        PushNotifications::Creator.new(
          user: user,
          title:
            "⚠️ Alert: #{
              transfer.creator.first_name.possessive
            } transfer was canceled.",
          body: 'Tap for more details',
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'transfers',
              alert_id: alert.id,
              team_id: transfer.account.team&.id
            ),
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def process_async
        process
      end

      private

      def transfer_frequency
        if transfer.recurring_transfer_id
          transfer.recurring_transfer.frequency.humanize(capitalize: false) +
            ' '
        else
          nil
        end
      end
    end
  end
end
