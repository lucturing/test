module Activity
  module PaySomeone
    class Sent < Activity::PaySomeone::Base
      include ApplicationHelper
      EVENT = 'payment_sent'

      def process
        return unless for_pay_someone?

        title = '🏦 Your payment was sent'
        alert_body =
          "Your #{payment_type} payment to #{recipient} was sent#{for_check_issue ? ' and funds were auto-deducted' : ''}."

        account
          .users
          .where.not(id: payment.creator.id)
          .each_with_index do |partner, i|
            ActivityEvent.create(
              user: partner,
              event: Activity::PaySomeone::PartnerSent::EVENT,
              meta: meta
            )
          end

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            source: payment,
            meta: meta.merge(grouping: 'move_money'),
            team: account.team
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
              team_id: account&.team&.id
            ),
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def body
        if account.joint?
          "Your #{payment_type} payment to #{recipient} was sent from Team #{account&.team&.name&.possessive} account."
        elsif account.individual?
          "Your #{payment_type} payment to #{recipient} was sent from your personal account."
        end
      end
    end
  end
end
