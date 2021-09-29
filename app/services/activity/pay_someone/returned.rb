module Activity
  module PaySomeone
    class Returned < Activity::PaySomeone::Base
      include ApplicationHelper
      EVENT = 'payment_returned'

      def process
        return unless for_pay_someone?

        title = "⚠️ Alert: Your #{payment_type} payment was returned"
        alert_body = 'The payment you sent was returned.'

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: alert_body,
            event: EVENT,
            source: payment,
            meta: meta.merge(grouping: 'move_money'),
            team: payment.account.team
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: 'Tap for more details',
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
    end
  end
end
