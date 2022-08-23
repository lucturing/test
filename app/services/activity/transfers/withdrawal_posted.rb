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
          Team #{account.team.name}
          #{transfer.to.nickname}
          #{cents_to_dollars_string(transfer.amount_in_cents)}
          #{transfer.cleared_at ? "Funds will be available on #{transfer.cleared_at.strftime('%b %d')}" : ''}
        BODY
        elsif account.individual?
          <<~BODY
          #{account.users.first.first_name.possessive} personal account
          #{transfer.to.nickname}
          #{cents_to_dollars_string(transfer.amount_in_cents)}
          #{transfer.cleared_at ? "Funds will be available on #{transfer.cleared_at.strftime('%b %d')}" : ''}
        BODY
        end
      end

      def process
        return unless transfer.present? && user.push_new_charges

        PushNotifications::Creator.new(
          user: user,
          title: 'Withdrawal notification',
          body: body,
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'transfers',
              team_id: transfer&.account&.team&.id
            ),
          no_rollup: true
        ).create
      end

      def process_async
        process
      end
    end
  end
end
