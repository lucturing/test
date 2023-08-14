module Activity
  module Vip
    class Disabled < Activity::Base
      include ApplicationHelper
      EVENT = 'vip_disabled'

      def account
        user.accounts.find_by(id: meta['account_id'])
      end

      def team
        @team ||= account.team
      end

      def process
        return false unless account && team
        return false if team.accounts.select(&:is_vip?).present?

        title = 'Status Alert ⚠️'
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            meta: meta.merge(grouping: 'direct_deposit'),
            expires_at: 2.weeks.from_now,
            team: team
          )

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: meta.merge(grouping: 'direct_deposit', alert_id: alert.id)
        ).create
      end

      def body
        if account.individual?
          'Unfortunately you no longer have VIP benefits on your personal account. To regain access - resume qualifying direct deposits to your account.'
        else
          "Unfortunately Team #{team.name} no longer has VIP benefits. To regain access - resume qualifying direct deposits to your account or keep an average daily balance of #{cents_to_dollars_string(Account::VIP_AVG_BALANCE_THRESHOLD)}."
        end
      end

      def process_async
        process
      end
    end
  end
end
