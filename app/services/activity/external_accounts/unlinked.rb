module Activity
  module ExternalAccounts
    class Unlinked < Activity::Base
      include ApplicationHelper

      EVENT = 'external_account_unlinked'

      def external_account
        @external_account ||= user.external_accounts.find_by(id: meta['id'])
      end

      def process
        return unless user
        return false if external_account.nil? || external_account.linked

        account_name =
          external_account.plaid_institution_name || external_account.name

        title = '⚠️ Alert: Your credit card is unlinked.'

        alert =
          Alert.create(
            user:,
            title:,
            subtitle:
              "We lost connection to your #{
                account_name
              } bill. Relink it to keep updating your bill reserve.",
            event: EVENT,
            source: external_account.bills.active.last,
            meta: meta.merge(grouping: 'bills')
          )

        PushNotifications::Creator.new(
          user:,
          title:,
          body: 'Tap for more details',
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'bills',
              alert_id: alert.id,
              team_id: external_account&.bills&.active&.last&.account&.team&.id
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
