module Activity
  module Cards
    class Activated < Activity::Base
      EVENT = 'card_activated'

      def process
        unless Alert.exists?(user: user, event: EVENT, meta: meta)
          Alert.create(
            user: user,
            title: 'Wahoo! Your card is activated and ready to use.',
            event: EVENT,
            meta: meta,
            expires_at: 7.days.from_now
          )
        end
      end

      def process_async
        process
      end
    end
  end
end
