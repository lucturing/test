module Activity
  module PaySomeone
    class Sent < Activity::PaySomeone::Base
      include ApplicationHelper
      EVENT = 'payment_sent'

      def process
        return unless for_pay_someone?

        payment_account
          .users
          .where.not(id: payment.creator.id)
          .each_with_index do |partner, i|
            ActivityEvent.create(
              user: partner,
              event: Activity::PaySomeone::PartnerSent::EVENT,
              meta: meta
            )
          end

        title = '🏦 Your payment was sent'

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

      def payment_account
        payment.account
      end

      def body
        if payment_account.joint?
          "Your #{payment_type} payment to #{recipient} was sent from Team #{possessive(payment_account.team.name)} account."
        elsif payment_account.individual?
          "Your #{payment_type} payment to #{recipient} was sent from your personal account."
        end
      end
    end
  end
end
