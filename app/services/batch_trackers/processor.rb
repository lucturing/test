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
      if respond_to?("process#{batch_type}")
        send("process#{batch_type}")
      else
        raise ProcessorError.new("undefined processor for #{batch_type}")
      end
    end

    def sameday_transfers
      # Get all the transfers in this batch and
      # for each limit type represented in the batch, process that limited set
      limit_types =
        Transfer
          .unprocessed
          .not_canceled
          .not_errored
          .where(batch_tracker: batch, account: account)
          .distinct(:limit_type)
          .pluck(:limit_type)

      limit_types.map do |lt|
        if LimitRestriction.limited_limit_type?(lt)
          BatchTrackers::Processors::LimitedTransfers
        else
          BatchTrackers::Processors::UnlimitedTransfers
        end.new(batch: batch, limit_type: lt).process
      end
    end
  end
end
