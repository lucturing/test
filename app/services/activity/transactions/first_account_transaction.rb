module Activity
  module Transactions
    class FirstAccountTransaction < Activity::Base
      EVENT = 'first_account_transaction'

      def transaction
        Tran.find_by(id: meta['transaction_id'])
      end

      def process
        return unless transaction
        Alert.create(
          user: user,
          title:
            "Yay! You #{transaction.credit? ? 'earned' : 'spent'} some money!",
          event: EVENT,
          expires_at: 10.days.from_now,
          meta: meta.merge(grouping: 'transaction')
        )
        notify_partner if user.partner && user.partner.push_new_charges
      end

      def process_async
        process
      end

      def notify_partner
        Alert.create(
          user: user.partner,
          title:
            "Yay! You #{transaction.credit? ? 'earned' : 'spent'} some money!",
          event: EVENT,
          expires_at: 10.days.from_now,
          meta: meta.merge(grouping: 'transaction')
        )
      end
    end
  end
end
