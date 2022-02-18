module Activity
  module Accounts
    class CardOnItsWay < Activity::Base
      EVENT = 'account_card_on_its_way'

      def account
        @account ||= Account.find_by(id: meta['id'])
      end

      def process
        !account || account&.miser? ? handle_miser : handle_other
      end

      def handle_miser
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            expires_at: 5.days.from_now,
            team: account&.team
          )

        if user.device_tokens.active.present?
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: push_body,
            event: EVENT,
            no_rollup: true,
            meta:
              meta.merge(
                grouping: 'overview',
                alert_id: alert.id,
                team_id: account&.team&.id
              )
          ).create
        end

        CardMailer.sent(user: user).deliver
      end

      def handle_other
        CardMailer.sent(user: user).deliver
        # this is going away in Kev's next PR
        # FboOptInMailer.account_open(user: user).deliver
      end

      def process_async
        process
      end

      private

      def title
        '💳  Made with Love 💳'
      end

      def body
        msg = <<~MSG
        Get excited! We’re preparing your Zeta cards now.
        Look out for a green envelope over the next 7 days.
        MSG
        msg.chomp
      end

      def push_body
        'Get excited! We’re preparing your Zeta cards now.'
      end
    end
  end
end
