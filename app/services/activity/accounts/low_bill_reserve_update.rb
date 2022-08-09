module Activity
  module Accounts
    class LowBillReserveUpdate < Activity::Base
      EVENT = 'low_bill_reserve_update'
      include ApplicationHelper
      include Activity::Concerns::LimitedSend

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        limit_send do
          alert =
            Alert.create(
              user: user,
              title: title,
              subtitle: body,
              event: EVENT,
              team: account&.team
            ) unless has_undismissed_alert?

          if user.push_balance_updates
            PushNotifications::Creator.new(
              user: user,
              title: title,
              body: body,
              event: EVENT,
              meta:
                meta.merge(
                  grouping: 'move_money',
                  alert_id: alert&.id,
                  team_id: account&.team&.id
                ),
              no_rollup: true,
              priority: 'high'
            ).create
          end
        end
      end

      def process_async
        process
      end

      def body
        if account.joint?
          "Is now a good time to add more funds to your Team #{account&.team&.name} account?"
        elsif account.individual?
          "Add more funds to your personal account's reserve."
        end
      end

      private

      def title
        'Action Recommended: Low bill reserve 🚨'
      end
    end
  end
end
