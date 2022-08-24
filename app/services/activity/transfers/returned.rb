module Activity
  module Transfers
    class Returned < Activity::Base
      include ApplicationHelper

      EVENT = 'transfer_returned'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def account
        @account ||= transfer.account
      end

      def title
        if account.joint?
          '⚠️  Alert: Transfer returned'
        elsif account.present?
          '⚠️ Alert: Transfer returned to your personal account'
        end
      end

      def body
        if account.joint?
          "Your #{transfer_frequency} $#{amount} transfer from Team #{account&.team&.name&.possessive} account was returned."
        elsif account.present?
          "Your #{transfer_frequency} $#{amount} transfer from your personal account was returned."
        end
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
