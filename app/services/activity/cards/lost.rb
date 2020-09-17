module Activity
  module Cards
    class Lost < Activity::Base
      def process
        true
      end

      def process_async
        process
      end
    end
  end
end
