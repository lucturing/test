module Activity
  module Transfers
    class Errored < Activity::Base
      include ApplicationHelper

      EVENT = 'transfer_errored'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def title
        if transfer.account.joint?
          '⚠️  Alert: Transfer canceled'
        elsif transfer.account.individual?
          '⚠️ Alert: Transfer canceled from your personal account'
        end
      end

      def body
        if transfer.account.joint?
          "Your #{transfer_frequency} $#{amount} transfer from Team #{transfer&.account&.team&.name&.possessive} account was canceled."
            .squish
        elsif transfer.account.individual?
          "Your #{transfer_frequency} $#{amount} transfer from your personal account was canceled."
            .squish
        end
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
            subtitle: body,
            event: event,
            source: transfer,
            meta: meta.merge(grouping: 'transfers'),
            team: transfer.account.team
          )
        PushNotifications::Creator.new(
          user: user,
          title: '⚠️ Alert: Transfer canceled',
          body: body,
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

      def amount
        cents_to_dollars(transfer.amount_in_cents)
      end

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
