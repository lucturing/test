module Activity
  module Vip
    class Disabled < Activity::Base
      EVENT = 'vip_disabled'

      def account
        user.accounts.find_by(id: meta['account_id'])
      end

      def team
        @team ||= account.team
      end

      def process
        return false unless account && team
        return false if team.accounts.select(&:is_vip).present?

        params = {
          user: user,
          title: 'Status Alert ⚠️',
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: meta.merge(grouping: 'direct_deposit')
        }

        if account.individual?
          params[:body] =
            'Unfortunately you no longer have VIP benefits on your personal account. To regain access - resume qualifying direct deposits to your account.'
        else
          params[:body] =
            "Unfortunately Team #{team.name} no longer has VIP benefits. To regain access - resume qualifying direct deposits to your account."
        end
        PushNotifications::Creator.new(params).create
      end

      def process_async
        process
      end
    end
  end
end
