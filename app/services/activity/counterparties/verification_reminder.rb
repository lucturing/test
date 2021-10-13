module Activity
  module Counterparties
    class VerificationReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'link_micro_deposits'

      def counterparty
        @counterparty ||= user.counterparties.find_by(id: meta['id'])
      end

      def process
        if counterparty.nil? ||
             counterparty.plaid_verification_status !=
               Counterparty::MANUAL_VERIFICATION_KEY
          return false
        end

        title = '⚠️ Alert: Verification needed'
        body =
          "Micro deposits have posted so it's time to verify your linked account."

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            meta: meta.merge(grouping: 'counterparties')
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'counterparties',
              alert_id: alert.id,
              team_id: counterparty&.account&.team&.id
            ),
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def process_async
        process
      end
    end
  end
end
