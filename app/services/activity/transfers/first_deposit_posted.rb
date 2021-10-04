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
          "Your first Zeta deposit has arrived. For your security, for your first 30 days, your transfers will be held for 5 business days. Your funds will be available #{
            transfer.completion_estimate.to_s(:month_and_day)
          }."

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: alert_body,
            event: EVENT,
            source: transfer,
            meta: meta,
            team: transfer.account.team
          )

        if user.push_new_charges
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
    end
  end
end
