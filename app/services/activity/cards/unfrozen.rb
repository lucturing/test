module Activity
  module Cards
    class Unfrozen < Activity::Base
      def process
        true
      end

      def process_async
        process
      end
    end
  end
end
