module Activity
  module Users
    class PartnerSendNote < Activity::Base
      include ApplicationHelper
      EVENT = 'partner_sendnote'

      def body
        partners = account.users.reject { |u| u.id == user.id }
        "Zeta makes it easy to send #{multi_partner_name_string(partners)} a note."
      end

      def process
        return unless account.present?
        return unless account.joint?

        title = 'Team work makes the dream work'

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            expires_at: 5.days.from_now
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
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

      def process_async
        process
      end

      private

      def account
        @account ||= Account.find_by(id: meta['id'])
      end
    end
  end
end
