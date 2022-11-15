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
          "Deposit to #{transfer.to.nickname}"
        elsif account.individual?
          "#{account.users.first.first_name.possessive} personal account"
        end
      end

      def body
        if account.joint?
          <<~BODY
          Team #{account.team.name}
          #{transfer.to.nickname}
          #{cents_to_dollars_string(transfer.amount_in_cents, include_plus: true)}
          Funds will be available on #{transfer.completion_estimate.strftime('%b %d')}
        BODY
        elsif account.individual?
          <<~BODY
          #{transfer.to.nickname}
          #{cents_to_dollars_string(transfer.amount_in_cents, include_plus: true)}
          Funds will be available on #{transfer.completion_estimate.strftime('%b %d')}
        BODY
        end&.chomp
      end

      def process
        unless transfer.present? &&
                 account.team.push_updates_to?(
                   user: user,
                   type: :push_new_charges
                 )
          return
        end

        to_name = transfer.to.try(:nickname) || transfer.to.name

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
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
