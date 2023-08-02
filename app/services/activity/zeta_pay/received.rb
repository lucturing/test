module Activity
  module ZetaPay
    class Received < Activity::Base
      include ApplicationHelper
      EVENT = 'zeta_pay_received'

      def process
        send_email
        create_alert
        send_push_notification
      end

      private

      def body
        "#{sender.first_name} sent #{amount} to your personal account using Zeta Pay."
      end

      def amount
        cents_to_dollars_string tx.amount_in_cents
      end

      def team
        Team.find_by(id: meta['team_id'])
      end

      def tx
        Tran.find_by(id: meta['transaction_id'])
      end

      def sender
        tx.transfer.creator
      end

      def send_email
        ZetaPayMailer.received(
          payee: user,
          payer: tx.transfer.creator,
          transaction: tx
        ).deliver_later
      end

      def create_alert
        Alert.create(
          user: user,
          title: "💰 You've got money!",
          subtitle: body,
          event: EVENT,
          source: tx.transfer,
          meta: meta.merge(grouping: 'zetapay'),
          expires_at: 2.weeks.from_now,
          team: team
        )
      end

      def send_push_notification
        return unless team.push_updates_to?(user: user, type: :push_new_charges)

        PushNotifications::Creator.new(
          user: user,
          title: 'Cha-Ching - you got money! 🤑',
          body: body,
          event: EVENT,
          meta: meta.merge(grouping: 'alerts'),
          no_rollup: true,
          priority: 'high'
        ).create
      end
    end
  end
end
