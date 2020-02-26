module Activity
  module Cards
    class Frozen < Activity::Base
      def process
        CardMailer.frozen(user: user, card: Card.find(meta['card_id'])).deliver
      end

      def process_async
        process
      end
    end
  end
end