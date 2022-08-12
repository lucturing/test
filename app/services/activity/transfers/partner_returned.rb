module Activity
  module Transfers
    class PartnerReturned < Activity::Base
      include ApplicationHelper

      EVENT = 'partner_transfer_returned'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def body
        "#{transfer.creator.first_name.possessive} #{transfer_frequency} #{
          cents_to_dollars_string transfer.amount_in_cents
        } transfer was returned."
      end

      def process
        return unless transfer
        return if transfer.creator_id == user.id

        title =
          "⚠️ Alert: #{
            transfer.creator.first_name.possessive
          } transfer was returned."

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers'),
            team: transfer.account.team
          )
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          no_rollup: true,
          meta:
            meta.merge(
              grouping: 'transfers',
              alert_id: alert.id,
              team_id: transfer.account.team&.id
            )
        ).create
      end

      def process_async
        process
      end

      private

      def transfer_frequency
        if transfer.frequency == 'onetime'
          'one-time'
        else
          transfer.frequency.humanize(capitalize: false)
        end
      end
    end
  end
end
