module TranEvents
  module Processors
    class HoldRelease
      attr_reader :tran_event, :data, :tx

      def initialize(tran_event:, data:)
        @tran_event = tran_event
        @data = OpenStruct.new(data)
      end

      def process
        @tx = Tran.find_by(external_trace_id: tran_event.trace_id)

        if tx && tx.persisted?
          tx.update(pending: false)

          tran_event.update(processed_at: Time.current, tran: tx)
        end

        tx
      end
    end
  end
end
