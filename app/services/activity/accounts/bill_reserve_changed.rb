module Activity
  module Accounts
    class BillReserveChanged < Activity::Base
      include ApplicationHelper

      EVENT = 'bill_reserve_changed'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def whos_responsible
        @whos_responsible = User.find_by(id: meta['responsible_id'])
      end

      def available_to_spend
        @available_to_spend ||= account.balances.available_checking_balance
      end

      def process
        return if previously_alerted?

        if account&.team&.push_updates_to?(
             user: user,
             type: :push_balance_updates
           )
          body =
            "#{
              whos_responsible&.first_name || 'Your partner'
            } turned on bill reserve."
          alert =
            Alert.create(
              user: user,
              title: 'Your money just got smarter 💡',
              subtitle: body,
              event: EVENT,
              expires_at: 5.days.from_now,
              team: account&.team
            )

          PushNotifications::Creator.new(
            user: user,
            title: 'Your money just got smarter 💡',
            body: body,
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'bill_reserve',
                alert_id: alert.id,
                team_id: account&.team&.id
              )
          ).create
        end
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end

      private

      def previously_alerted?
        Alert.where(user: user, event: EVENT).exists?
      end
    end
  end
end
