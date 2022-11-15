module Activity
  module Transfers
    class FirstDepositPosted < Activity::Base
      EVENT = 'first_ach_deposit_posted'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        return unless transfer.present?

        title = 'Woo hoo! Here we go 🚛 💰'
        alert_body =
          'Your first Zeta deposit has arrived. Your funds are now available.'

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: alert_body,
            event: EVENT,
            source: transfer,
            meta: meta,
            team: team
          )

        if team.push_updates_to?(user: user, type: :push_new_charges)
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: 'Your first Zeta deposit has arrived.',
            event: EVENT,
            meta: {
              grouping: 'transaction',
              alert_id: alert.id,
              team_id: transfer.account.team&.id
            },
            no_rollup: true,
            priority: 'high'
          ).create
        end
      end

      def process_async
        process
      end

      private

      def team
        @team ||= transfer.account.team
      end
    end
  end
end
