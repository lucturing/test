module Activity
  module Vip
    class Enabled < Activity::Base
      EVENT = 'vip_enabled'

      def tx
        @tx ||= Tran.find_by(account_id: user.accounts, id: meta['tran_id'])
      end

      def team
        @team ||= tx.account.team
      end

      def process
        return false unless team && tx
        if team.accounts.where.not(id: tx.account_id).select(&:is_vip?).present?
          return false
        end

        body =
          'Your Zeta VIP status comes with a 4x interest boost to help you get to your goals quicker. Enjoy 😁 💰.'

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

        AccountMailer.vip_enabled(user: user, account: tx.account).deliver
      end

      def title
        if tx.account.individual?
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
