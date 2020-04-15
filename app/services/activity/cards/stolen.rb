module Activity
  module Cards
    class Stolen < Activity::Base
      def process
        CardMailer.stolen(user: user, card: Card.find(meta['id'])).deliver
      end

      def process_async
        process
      end
    end
  end
end