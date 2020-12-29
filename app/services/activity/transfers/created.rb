module Activity
  module Transfers
    class Created < Activity::Base
      include ApplicationHelper

      EVENT = 'transfer_created'


      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])

      def process
        return false unless transfer
        return false if transfer.book?

        if transfer.book?
          handle_book
        else
          handle_external
        end

        Alert.create(
          user: user,
          title: title,
          subtitle: "",
          event: EVENT,
          expires_at: 10.days.from_now
        )
      end

      def handle_book

      end

      def handle_external
        adj = transfer.direction == 'credit' ? 'deposit' : 'withdrawal'

        title = if user.id == transfer.creator.id
          "You setup a #{adj} for #{cents_to_dollars_string transfer.amount_in_cents}."
        else
          "#{transfer.creator.first_name} setup a #{adj} for #{cents_to_dollars_string transfer.amount_in_cents}."
        end
      end

      def process_async
        process
      end
    end
  end
end
