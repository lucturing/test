module TranEvents
  module Processors
    class Hold
      attr_reader :tran_event, :data, :tx

      def initialize(tran_event:, data:)
        @tran_event = tran_event
        @data = OpenStruct.new(data)
      end

      def process
        @tx = Tran.find_by(external_trace_id: tran_event.trace_id)
        return tx if tx

        @tx =
          begin
            Transactions::Handlers::Creator.new(
              data: data,
              account: tran_event.account
            ).process
          rescue ActiveRecord::RecordNotUnique
            return nil
          end

        # If the Creator raises a RecordNotUnique exception, then the transaction
        # has already been created (potentially from out-of-order events in
        # the workflow) and bypassed this stage. Its data may have changed, and we dont want
        # to revert it back to pending state as it may have already cleared.
        return unless tx&.persisted?

        tx.update(pending: true)
        Fraud::AssessTransactionRiskJob.perform_later(tx_id: tx.id)
        tran_event.update(processed_at: Time.current, tran: tx)

        tx
      end
    end
  end
end
