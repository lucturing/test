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
        if team.accounts.where.not(id: tx.account_id).select(&:is_vip).present?
          return false
        end

        params = {
          user: user,
          body:
            'Your Zeta VIP status comes with a 4x interest boost to help you get to your goals quicker. Enjoy 😁 💰.',
          event: EVENT,
          no_rollup: true,
          priority: 'high',
          meta: meta.merge(grouping: 'transaction', id: tx&.id)
        }

        if tx.account.individual?
          params[:title] =
            'Congratulations! Your personal account has been upgraded.'
        else
          params[:title] =
            "Congratulations! Team #{team.name} has been upgraded."
        end
        PushNotifications::Creator.new(params).create

        AccountMailer.vip_enabled(user: user, account: tx.account).deliver
      end

      def process_async
        process
      end
    end
  end
end
