module Activity
  module Cards
    class Activated < Activity::Base
      EVENT = 'card_activated'

      # Does nothing for now; the event is left over from early days
      # when our first banking partner supported this kind of instrumentation.
      def process
        # unless Alert.exists?(user: user, event: EVENT, meta: meta)
        #   Alert.create(
        #     user: user,
        #     title: 'Wahoo! Your card is activated and ready to use.',
        #     event: EVENT,
        #     meta: meta,
        #     expires_at: 7.days.from_now
        #   )
        # end
        true
      end

      def process_async
        process
      end
    end
  end
end
