module BatchTrackers
  module Processors
    module LimitedTransfers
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
            account: account
          )
      end

      def process
        to_process
          .pluck(:id)
          .map do |xfer_id|
            Transfers::SubmittalJob.perform_later(transfer_id: xfer_id)
          end
      end
    end
  end
end
