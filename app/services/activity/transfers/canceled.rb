module Activity
  module Transfers
    class Canceled < Activity::Base
      include ApplicationHelper

      EVENT = 'transfer_canceled'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        unless transfer&.creator_id == user.id &&
                 transfer&.involved_account.present?
          return
        end

        transfer
          .involved_account
          .users
          .where.not(id: user.id)
          .each do |partner|
            ActivityEvent.create(
              user: partner,
              event: Activity::Transfers::PartnerErrored::EVENT,
              meta: meta
            )
          end

        alert =
          Alert.create(
            user: user,
            title: '⚠️ Alert: Transfer canceled',
            subtitle: 'Your transfer was canceled.',
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers'),
            team: transfer.account.team
          )
        PushNotifications::Creator.new(
          user: user,
          title: '⚠️ Alert: Transfer canceled',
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
    end
  end
end
