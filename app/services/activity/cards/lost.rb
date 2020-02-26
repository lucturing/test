module Activity
  module Cards
    class Lost < Activity::Base
      def process
        CardMailer.lost(user: user, card: Card.find(meta['card_id'])).deliver
      end

      def process_async
        process
      end
    end
  end
end