module Activity
  module Transfers
    class WithdrawalPosted < Activity::Base
      include ApplicationHelper
      EVENT = 'withdrawal_posted'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def account
        @account ||= transfer.account
      end

      def body
        if account.joint?
          <<~BODY
          Team #{team.name}
          #{transfer.to.nickname}
          #{cents_to_dollars_string(transfer.amount_in_cents)}
          #{transfer.cleared_at ? "#{transfer.cleared_at.strftime('%b %d')}" : ''}
        BODY
        elsif account.individual?
          <<~BODY
          #{account.users.first.first_name.possessive} personal account
          #{transfer.to.nickname}
          #{cents_to_dollars_string(transfer.amount_in_cents)}
          #{transfer.cleared_at ? "#{transfer.cleared_at.strftime('%b %d')}" : ''}
        BODY
        end&.chomp
      end

      def process
        unless transfer.present? &&
                 team.push_updates_to?(user: user, type: :push_new_charges)
          return
        end

        PushNotifications::Creator.new(
          user: user,
          title: 'Withdrawal notification',
          body: body,
          event: EVENT,
          meta: meta.merge(grouping: 'transfers', team_id: team.id),
          no_rollup: true
        ).create
      end

      def process_async
        process
      end

      private

      def team
        @team ||= transfer.account.team
      end
    end
  end
end
