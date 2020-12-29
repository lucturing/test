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
        return false unless transfer && transfer.book? && goal
        return false if transfer.creator.id == user.id

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta: { id: goal.id, grouping: 'goals' }
        ).create
      end

      def goal
        @goal ||= transfer.from_type == 'Goal' ? transfer.from : transfer.to
      end

      def title
        adj = transfer.to_type == 'Goal' ? 'deposited to' : 'withdrew from'
        # nice
        "#{transfer.creator.first_name} #{adj} #{goal.nickname}."
      end

      def body
        amt = cents_to_dollars_string transfer.amount_in_cents
        adj =
          if transfer.to_type == 'Goal'
            "deposited #{amt} to"
          else
            "withdrew #{amt} from"
          end

        "#{transfer.creator.first_name} #{adj} #{goal.nickname}. Tap to view"
      end

      def process_async
        process
      end
    end
  end
end
