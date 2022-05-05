module Activity
  module Transfers
    class Returned < Activity::Base
      include ApplicationHelper

      EVENT = 'transfer_returned'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        return unless transfer.creator.is_a?(User)
        return unless transfer&.creator_id == user.id

        transfer
          .involved_account
          .users
          .where.not(id: user.id)
          .each do |partner|
            ActivityEvent.create(
              user: partner,
              event: Activity::Transfers::PartnerReturned::EVENT,
              meta: meta.merge(id: transfer.id)
            )
          end

        alert =
          Alert.create(
            user: user,
            title: '⚠️ Alert: Transfer returned',
            subtitle: 'Your transfer was returned.',
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers'),
            team: transfer.account.team
          )
        PushNotifications::Creator.new(
          user: user,
          title: '⚠️ Alert: Transfer returned',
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
