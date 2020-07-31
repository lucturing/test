module Activity
  module Transactions
    class NewTransaction < Activity::Base
      include ApplicationHelper

      EVENT = 'new_transaction'

      def transaction
        @transaction ||= Tran.find(meta['id'])
      end

      def process
        if user.push_new_charges
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: '',
            event: EVENT,
            meta: meta.merge(grouping: 'transaction')
          ).create
        end
      end

      def process_async
        process
      end

      def title
        str = 'Your '
        str += 'Zeta Account made a purchase for '
        str += "$#{cents_to_dollars(transaction.amount_in_cents)} "
        str + "at #{transaction.name}"
      end
    end
  end
end
