module Activity
  module Transfers
    class BookProcessed < Activity::Base
      include ApplicationHelper

      EVENT = 'book_transfer_processed'

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        return false unless user.push_partner_alerts
        return false unless transfer && transfer.internal_book? && subaccount
        return false if transfer.creator.id == user.id

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          no_rollup: true,
          meta: {
            id: subaccount.id,
            team_id: subaccount.account.team&.id,
            grouping: 'goals'
          }
        ).create
      end

      def subaccount
        @subaccount ||=
          transfer.from&.is_a?(Subaccount) ? transfer.from : transfer.to
      end

      def title
        to_name = transfer.to.try(:nickname) || transfer.to.name
        "New transfer to #{to_name}"
      end

      def body
        from_name = transfer.from.try(:nickname) || transfer.from.name
        "From #{transfer.from.nickname} \n#{
          cents_to_dollars_string transfer.amount_in_cents
        }"
      end

      def process_async
        process
      end
    end
  end
end
