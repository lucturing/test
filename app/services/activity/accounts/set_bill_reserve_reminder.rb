module Activity
  module Accounts
    class SetBillReserveReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'set_bill_reserve_reminder'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        return unless account
        return if user.accounts.flat_map(&:bill_ids).present?

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            team: account&.team,
            meta: meta.merge(grouping: 'bill_reserve')
          )

        if account.team.push_updates_to?(
             user: user,
             type: :push_balance_updates
           )
          PushNotifications::Creator.new(
            user: user,
            title: title,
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

      def body
        if account.joint?
          "Get ahead of the game and set up Team #{account&.team&.name&.possessive} Bill Reserve"
        elsif account.individual?
          'Get ahead of the game and set up your personal Bill Reserve.'
        end
      end

      def process_async
        process
      end

      private

      def title
        '💡 Zeta Insider Tip: Let’s Prep'
      end
    end
  end
end
