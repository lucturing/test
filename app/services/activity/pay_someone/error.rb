module Activity
  module PaySomeone
    class Error < Activity::PaySomeone::Base
      include ApplicationHelper
      EVENT = 'payment_errored'

      def process
        return unless for_pay_someone?

        title = "⚠️ Alert: Your #{payment_type} payment had an error"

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
              team_id: payment&.account&.team&.id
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
          "There was an error with your #{amount} #{payment_type} to #{recipient} sent from your Team #{account.team.name} account."
        elsif account.individual?
          "There was an error with your #{amount} #{payment_type} to #{recipient} sent from your personal account."
        end
      end
    end
  end
end
