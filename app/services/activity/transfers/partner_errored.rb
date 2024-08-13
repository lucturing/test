module Activity
  module Transfers
    class PartnerErrored < Activity::Base
      include ApplicationHelper

      EVENT = 'partner_transfer_errored'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        return unless transfer
        return if transfer.creator_id == user.id

        title =
          "⚠️ Alert: #{
            transfer.creator.first_name.possessive
          } transfer was canceled."

        body =
          "#{transfer.creator.first_name.possessive} #{transfer_frequency} #{
            cents_to_dollars_string transfer.amount_in_cents
          } transfer was canceled."

        alert =
          Alert.create(
            user:,
            title:,
            subtitle: body,
            event:,
            source: transfer,
            meta: meta.merge(grouping: 'transfers'),
            team: transfer.account.team
          )
        PushNotifications::Creator.new(
          user:,
          title:
            "⚠️ Alert: #{
              transfer.creator.first_name.possessive
            } transfer was canceled.",
          body:,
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
        transfer.humanized_frequency
      end
    end
  end
end
