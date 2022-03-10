module TranEvents
  module Processors
    class HoldRelease < Base
      EXTERNAL_TYPE = 'hold_release'
      attr_reader :tran_event, :data, :tx

      def initialize(tran_event:, data:)
        @tran_event = tran_event
        @data = OpenStruct.new(data)
      end

      # We should never have a hold_release without a prior hold. If the tx
      # cannot be found, do nothing, it will be reprocessed later.
      def process
        @tx = Tran.find_by(external_trace_id: tran_event.trace_id)

        return unless tx&.persisted?

        # At the hold_release stage, the funds are about to clear and the tx
        # should no longer be 'pending'.
        update_args = { pending: false, charged_at: charged_at }

        unless tx.clearance_processed_at
          update_args[:archived_at] = Time.current
          update_args[:archived_reason] = 'hold released'
        end

        tx.update(update_args)
        tran_event.update(processed_at: Time.current, tran: tx)

        tx
      end
    end
  end
end
