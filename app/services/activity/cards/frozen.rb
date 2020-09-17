module Activity
  module Cards
    class Frozen < Activity::Base
      def process
        true
      end

      def process_async
        process
      end
    end
  end
end
