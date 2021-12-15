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

        title = 'Your payment was sent'
        alert_body =
          "Your #{payment_type} payment to #{recipient} was sent#{for_check_issue ? ' and funds were auto-deducted' : ''}."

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
      end

      def payment_account
        payment.account
      end
    end
  end
end
