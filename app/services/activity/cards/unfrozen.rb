module Activity
  module Cards
    class Unfrozen < Activity::Base
      def process
        CardMailer.unfrozen(user: user, card: Card.find(meta['card_id'])).deliver
      end

      def process_async
        process
      end
    end
  end
end