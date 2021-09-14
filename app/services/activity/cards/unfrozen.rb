module Activity
  module Cards
    class Unfrozen < Activity::Base
      # Does nothing for now; the event is left over from early days
      # when our first banking partner supported this kind of instrumentation.
      def process
        true
      end

      def process_async
        process
      end
    end
  end
end
