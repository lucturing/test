module BatchTrackers
  class ProcessorError < StandardError
  end
  class Processor
    attr_reader :batch

    delegate :batch_type, :account to: :batch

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
      executed_providers = {}
      LimitRestriction::ALL_LIMIT_TYPES.map{|lt| executed_set[lt] = []}

      # Get all the transfers in this batch
      xfers =
        Transfer
          .unprocessed
          .not_canceled
          .where(batch_tracker: batch, account: account)
      
      # for each limit type represented in the batch, process that limited set
      xfers.distinct(:limit_type).pluck(:limit_type).map do |lt|
        limited_objs = xfers.where(limit_type: lt)
        next unless limited_objs.present?

        if LimitRestriction.limited_limit_type?(lt)
          # check limits
        else
          # process right away
          limited_objs.pluck(:id).map do |obj_id|
            Transfers::SubmittalJob.perform_later(transfer_id: obj_id)
            executed_providers
          end
        end
      end
        ready_ids.map do |xfer_id|
          
        end
        Canary::Feeder.trigger(
          'transfers.send_batch_notification',
          { count: ready_ids.count, provider: provider, service: 'sameday' }
        )
      end
    end

  end
end
