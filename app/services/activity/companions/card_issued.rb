module Activity
  module Companions
    class CardIssued < Activity::Base
      include ApplicationHelper
      EVENT = 'companion_card_issued'

      # On-press inapp:  Redirect to Zeta wallet.
      def process
        Alert.create(
          user: user,
          title: 'Be on the lookout 👀 📫',
          subtitle:
            "#{companion.first_name.possessive} Companion card should arrive within the next 7 - 14 business days. Keep an eye out for that white envelope.",
          event: EVENT,
          team: account.team,
          meta: meta.merge(grouping: 'cards')
        )

        CompanionMailer.card_issued(
          user: user,
          account: account,
          companion: companion
        ).deliver_later
      end

      def process_async
        process
      end

      private

      def companion
        @companion ||= Companion.find(meta['companion_id'])
      end

      def account
        @account ||= Account.find(meta['account_id'])
      end
    end
  end
end
