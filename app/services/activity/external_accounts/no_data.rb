module Activity
  module ExternalAccounts
    class NoData < Activity::Base
      include ApplicationHelper

      EVENT = 'external_account_no_data'

      def external_account
        @external_account ||= user.external_accounts.find_by(id: meta['id'])
      end

      def process
        return unless user
        if external_account.nil? || external_account.bills.active.empty?
          return false
        end

        bill = external_account.bills.active.first

        account_name =
          external_account.plaid_institution_name || external_account.name

        title = "⚠️ Your #{account_name} card is unable to share data."

        alert =
          Alert.create(
            user:,
            title:,
            subtitle: 'Tap here to manage this bill manually.',
            event: EVENT,
            meta: meta.merge(grouping: 'bills')
          )

        PushNotifications::Creator.new(
          user:,
          title:,
          body: 'Tap here to manage this bill manually.',
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'bills',
              alert_id: alert.id,
              team_id: bill&.account&.team&.id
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
