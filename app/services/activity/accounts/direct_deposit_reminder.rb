module Activity
  module Accounts
    class DirectDepositReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'direct_deposit_reminder'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        return if has_direct_deposit?

        alert =
          Alert.create(
            user: user,
            title: '💡 Zeta Insider Tip:',
            subtitle:
              'Link direct deposit to Zeta so your card is always ready to go.',
            event: EVENT,
            meta: meta.merge(grouping: 'direct_deposit'),
            team: account&.team
          )

        if user.push_tokens.present?
          PushNotifications::Creator.new(
            user: user,
            title: '💡 Zeta Insider Tip:',
            body:
              'Link direct deposit to Zeta so your card is always ready to go.',
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'alerts',
                alert_id: alert.id,
                team_id: account&.team&.id
              )
          ).create
        end
      end

      def process_async
        process
      end

      def has_direct_deposit?
        Tran.where(direct_deposit: true, account_id: user.account_ids).exists?
      end
    end
  end
end
