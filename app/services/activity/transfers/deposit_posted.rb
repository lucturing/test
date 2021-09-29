module Activity
  module Transfers
    class DepositPosted < Activity::Base
      include ApplicationHelper
      EVENT = 'deposit_posted'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        return unless transfer.present? && user.push_new_charges

        to_name = transfer.to.try(:nickname) || transfer.to.name

        PushNotifications::Creator.new(
          user: user,
          title: "Deposit to #{to_name}",
          body:
            "+#{
              cents_to_dollars_string transfer.amount_in_cents
            } \nFunds will be available on #{
              transfer.completion_estimate.to_s(:month_and_day)
            }",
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
