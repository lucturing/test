module Activity
  module Transfers
    class Returned < Activity::Base
      include ApplicationHelper

      EVENT = 'transfer_returned'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        return unless transfer
        # TODO: Separate informative alert to be added for partner
        return unless transfer.creator_id == user.id

        alert =
          Alert.create(
            user: user,
            title: '⚠️ Alert: Transfer returned',
            subtitle: 'Your transfer was returned. Tap here for more info.',
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers')
          )
        PushNotifications::Creator.new(
          user: user,
          title: '⚠️ Alert: Transfer returned',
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
