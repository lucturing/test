module Activity
  module PaySomeone
    class PartnerSent < Activity::PaySomeone::Base
      include ApplicationHelper
      EVENT = 'partner_payment_sent'

      def process
        return unless for_pay_someone?

        title = "#{payment.creator.first_name} sent a payment"
        body = "#{payment_type} payment to #{recipient} was sent."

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
            )
        ).create
      end

      def payment_type
        if payment.is_a?(Transfer)
          payment.wire? ? 'A wire' : 'An ACH'
        else
          'A check'
        end
      end
    end
  end
end
