module Activity
  module Transfers
    class Errored < Activity::Base
      include ApplicationHelper

      EVENT = 'transfer_errored'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def alert_body
        "There aren’t enough funds to complete your #{transfer_frequency}#{
          cents_to_dollars_string transfer.amount_in_cents
        } transfer. Add more funds and try again."
      end

      def process
        return unless transfer
        # TODO: Separate informative alert to be added for partner
        return unless transfer.creator_id == user.id

        alert =
          Alert.create(
            user: user,
            title: '⚠️ Alert: Transfer canceled',
            subtitle: alert_body,
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers')
          )
        PushNotifications::Creator.new(
          user: user,
          title: '⚠️ Alert: Transfer canceled',
          body: 'Tap for more details',
          event: EVENT,
          meta: meta.merge(grouping: 'transfers', alert_id: alert.id),
          no_rollup: true,
          priority: 'high'
        ).create

        TransferMailer.error(transfer: transfer, user: user).deliver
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
