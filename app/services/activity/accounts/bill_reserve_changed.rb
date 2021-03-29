module Activity
  module Accounts
    class BillReserveChanged < Activity::Base
      include ApplicationHelper

      EVENT = 'bill_reserve_changed'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def available_to_spend
        @available_to_spend ||= account.balances.available_checking_balance
      end

      def process
        if user.push_balance_updates
          alert =
            Alert.create(
              user: user,
              title: 'Your bill reserve was set.',
              subtitle:
                "#{user.partner&.first_name} set a bill reserve target.",
              event: EVENT,
              expires_at: 5.days.from_now
            )

          PushNotifications::Creator.new(
            user: user,
            title: 'Your bill reserve was set.',
            body:
              "#{
                user.partner&.first_name
              } set a bill reserve target. Your new available to spend is $#{
                cents_to_dollars available_to_spend
              }. 🧾",
            event: EVENT,
            meta: meta.merge(grouping: 'bill_reserve', alert_id: alert.id)
          ).create
        end
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
