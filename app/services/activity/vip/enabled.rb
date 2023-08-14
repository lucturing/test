module Activity
  module Vip
    class Enabled < Activity::Base
      EVENT = 'vip_enabled'

      def tx
        @tx ||= account.trans.find_by(id: meta['tran_id'])
      end

      def account
        @account ||= user.accounts.find_by(id: meta['account_id'])
      end

      def team
        @team ||= user.teams.find_by(id: meta['team_id'])
      end

      def process
        return false unless team

        body =
          "Your Zeta VIP status comes with #{Account.current_vip_apy}% APY to help you get to your goals quicker. Enjoy 😁 💰."

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            source: tx,
            meta: meta.merge(grouping: 'transaction'),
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
          meta:
            meta.merge(
              grouping: 'transaction',
              alert_id: alert.id,
              team_id: team.id
            )
        ).create

        AccountMailer.vip_enabled(user: user, account: account).deliver
      end

      def title
        if account.individual?
          'Congratulations! Your personal account has been upgraded.'
        else
          "Congratulations! Team #{team.name} has been upgraded."
        end
      end

      def process_async
        process
      end
    end
  end
end
