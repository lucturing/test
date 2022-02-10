module Activity
  module Users
    class PartnerSendNote < Activity::Base
      EVENT = 'partner_sendnote'

      def process
        partner_name = user.partners.map(&:first_name).to_sentence

        title = "Tell #{partner_name} you're here"
        subtitle =
          "Team work makes the dream work. Zeta makes it easy to send #{
            partner_name
          } a note."

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: subtitle,
            event: EVENT,
            expires_at: 5.days.from_now
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: 'Welcome to Zeta. Your account is now open.',
          event: EVENT,
          no_rollup: true,
          meta:
            meta.merge(
              grouping: 'overview',
              alert_id: alert.id,
              team_id: account&.team&.id
            )
        ).create

        if user.user_type != 'primary'
          UserMailer.partner_claimed(
            user: account&.primary_user || user.partner
          ).deliver
        end
      end

      def process_async
        process
      end

      private

      def account
        @account ||=
          user.accounts.open.not_pending_closure.order(created_at: :desc).first
      end
    end
  end
end
