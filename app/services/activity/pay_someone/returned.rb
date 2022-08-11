module Activity
  module PaySomeone
    class Returned < Activity::PaySomeone::Base
      include ApplicationHelper
      EVENT = 'payment_returned'

      def process
        return unless for_pay_someone?

        title = "⚠️ Alert: Your #{payment_type} payment was returned"

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            source: payment,
            meta: meta.merge(grouping: 'move_money'),
            team: payment.account.team
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'pay_someone',
              alert_id: alert.id,
              team_id: payment.account.team&.id
            ),
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def account
        @account ||= payment.account
      end

      def body
        if account.joint?
          "The #{payment_type} you sent from Team #{possessive(account.team.name)} account to #{recipient} was returned."
        elsif account.individual?
          "The #{payment_type} you sent from your personal account was returned."
        end
      end
    end
  end
end
