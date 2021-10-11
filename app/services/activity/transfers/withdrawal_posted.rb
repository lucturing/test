module Activity
  module Transfers
    class WithdrawalPosted < Activity::Base
      include ApplicationHelper
      EVENT = 'withdrawal_posted'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        return unless transfer.present? && user.push_new_charges

        from_name = transfer.from.try(:nickname) || transfer.from.name

        PushNotifications::Creator.new(
          user: user,
          title: "Withdrawal from #{from_name}",
          body:
            "-#{cents_to_dollars_string transfer.amount_in_cents} \n#{
              Date.current.to_s(:month_and_day)
            }",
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
