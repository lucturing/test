module BatchTrackers
  module Processors
    # Unlimited transfers are transfers for processing that do not need run
    # through velocity limit controls
    class UnlimitedTransfers
      attr_reader :batch, :limit_type

      delegate :account, to: :batch

      def initialize(batch:, limit_type:)
        @batch = batch
        @limit_type = limit_type
      end

      def to_process
        @to_process ||=
          Transfer.unprocessed.not_canceled.not_errored.where(
            batch_tracker: batch,
            account: account,
            limit_type: limit_type
          )
      end

      def process
        to_process
          .pluck(:id)
          .map do |xfer_id|
            Transfers::SubmittalJob.perform_later(transfer_id: xfer_id)
          end

        SystemLog.create(
          context: 'info',
          event: "#{batch.batch_type}_#{limit_type}_processed",
          message: 'Batch successfully processed',
          data: {
            date: Date.current,
            batch_id: batch.id
          },
          object: account
        )
      end
    end
  end
end
