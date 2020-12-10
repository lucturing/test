module Activity
  module Accounts
    class CardOnItsWay < Activity::Base
      EVENT = 'account_card_on_its_way'

      def process
        Alert.create(
          user: user,
          title: 'Your cards are on their way',
          subtitle: 'Look out for a green envelope over the next 7 days.',
          event: EVENT,
          expires_at: 5.days.from_now
        )
        CardMailer.sent(user: user).deliver
      end

      def process_async
        process
      end
    end
  end
end
