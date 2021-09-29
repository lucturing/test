module BatchTrackers
  class ProcessorError < StandardError
  end

  class Processor
    attr_reader :batch

    delegate :batch_type, :account, to: :batch

    def initialize(batch:)
      @batch = batch
    end

    def process
      if respond_to?("process_#{batch_type}")
        send("process_#{batch_type}")
      else
        raise ProcessorError.new("undefined processor for #{batch_type}")
      end
    end

    # Standard generally constitutes standard ach, book, zeta_book
    def process_standard_transfers
      run_transfer_batch
    end

    # Sameday generally consitiutes sameday ach (including crossbank ach) and wires
    def process_sameday_transfers
      run_transfer_batch
    end

    def batch_limit_types
      @batch_limit_types ||=
        Transfer
          .unprocessed
          .not_canceled
          .not_errored
          .where(batch_tracker: batch, account: account)
          .distinct(:limit_type)
          .pluck(:limit_type)
    end

    def run_transfer_batch
      # Get all the transfers in this batch and
      # for each limit type represented in the batch, process that limited set
      batch_limit_types.map do |lt|
        if LimitRestriction.limited_limit_type?(lt)
          BatchTrackers::Processors::LimitedTransfers
        else
          BatchTrackers::Processors::UnlimitedTransfers
        end.new(batch: batch, limit_type: lt).process
      end

      batch.update(completed_at: Time.current)
    end
  end
end
