module TranEvents
  module Processors
    class Base
      private

      def posted_at
        TranEvent
          .clearance
          .where(trace_id: data.trace_id)
          .minimum(:extended_timestamp)
      end

      def charged_at
        previous =
          TranEvent.where(trace_id: data.trace_id).minimum(:extended_timestamp)
        current = Time.parse(data.extended_timestamp)
        [current, previous].compact.min
      end
    end
  end
end
