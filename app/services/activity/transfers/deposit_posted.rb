module Activity
  module Transfers
    class DepositPosted < Activity::Base
      include ApplicationHelper
      EVENT = 'deposit_posted'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def account
        @account ||= transfer.account
      end

      def title
        if account.joint?
          "Deposit to Team #{account.team.name}"
        elsif account.individual?
          "Deposit to #{account.users.first.first_name.possessive} personal account"
        end
      end

      def body
        <<~BODY.strip.chomp
          Added #{cents_to_dollars_string(transfer.amount_in_cents, include_plus: true)} to #{transfer.to.nickname}
          #{transfer.completion_estimate&.after?(Date.current) ? "Funds will be available on #{transfer.completion_estimate.strftime('%b %d')}" : ''}
        BODY
      end

      def process
        unless transfer.present? &&
               account.team.push_updates_to?(
                 user:,
                 type: :push_new_charges
               )
          return
        end

        PushNotifications::Creator.new(
          user:,
          title:,
          body:,
          no_rollup: true,
          event: EVENT,
          meta:
            meta.merge(
              grouping: 'transfers',
              team_id: transfer.account.team&.id
            )
        ).create
      end

      def process_async
        process
      end
    end
  end
end
