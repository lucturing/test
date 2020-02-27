module Activity
  module Cards
    class Damaged < Activity::Base
      def process
        CardMailer.damaged(user: user, card: Card.find(meta['id'])).deliver
      end

      def process_async
        process
      end
    end
  end
end