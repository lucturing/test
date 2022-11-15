module Activity
  module Transfers
    class FirstDepositFundsAvailable < Activity::Base
      include ApplicationHelper

      EVENT = 'first_ach_deposit_funds_available'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        return unless transfer.present?
        return if previously_alerted?

        title = 'Something’s Happening 👀'
        body =
          "Your #{
            cents_to_dollars_string transfer.amount_in_cents
          } deposit will be available tomorrow."

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            source: transfer,
            meta: meta.merge(grouping: 'transfers'),
            team: team
          )

        if team.push_updates_to?(user: user, type: :push_new_charges)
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
        end
      end

      def process_async
        process
      end

      private

      def team
        @team ||= transfer.account.team
      end

      def previously_alerted?
        Alert.where(user: user, event: EVENT).exists?
      end
    end
  end
end
