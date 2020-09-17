module Activity
  module Cards
    class Stolen < Activity::Base
      def process
        true
      end

      def process_async
        process
      end
    end
  end
end
